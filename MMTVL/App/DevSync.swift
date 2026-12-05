import AppKit
import Darwin
import Foundation
import os
import Security

/// M17 L7: production copies its setup to MMTVL Dev, in a launch mode with no window
/// (`open -W -g -n "/Applications/MMTVL.app" --args -syncToDev YES`), then exits 0 (everything copied) or 1.
/// In order: 1. refuse while another production MMTVL or MMTVL Dev runs; 2. find `MMTVL Dev.app` beside this app
/// and check its signature; 3. Dev's folder (a real directory, mode 0700), the Keychain setup (only the login
/// keychain), then the settings files (`launchAtLogin` off, Dev's own `castDeviceID`); 4. the Keychain accounts, in
/// the login keychain only, into items Dev can read without a prompt (findings B); 5. `sync-result.json`.
/// **Never logs or writes a value:** file names, account names and statuses only. In MMTVL Dev the argument does
/// nothing. Debug builds only: `-syncToDevApp <path>` names the Dev app (the Staging build in `build/`).
nonisolated enum DevSync {
    static let logger = Logger(subsystem: "dev.mmtvl.launcher", category: "DevSync")

    static let resultFileName = "sync-result.json"
    static let devAppName = "MMTVL Dev.app"

    /// Dev's designated requirement: its bundle id, signed by Apple for the team. With `developerIDOnly` (every
    /// build but Debug, security L-2) the certificate must also be a Developer ID Application one (the Developer ID
    /// intermediate's and leaf's marker extensions); Debug accepts the Apple Development-signed Staging build too.
    static func devRequirement(developerIDOnly: Bool) -> String {
        let base = #"identifier "dev.mmtvl.launcher.dev" and anchor apple generic and certificate leaf[subject.OU] = "H846CY8RB4""#
        guard developerIDOnly else { return base }
        return base + " and certificate 1[field.1.2.840.113635.100.6.2.6] exists"
            + " and certificate leaf[field.1.2.840.113635.100.6.1.13] exists"
    }

    static let devRequirement = devRequirement(developerIDOnly: !isDebugBuild)

    /// The files copied, in this order. `guide.sqlite` comes with its `-wal` and `-shm`, so a file production
    /// doesn't have (a checkpointed WAL) is removed from Dev too.
    static let fileNames = [
        AppSettings.fileName, LaunchItemStore.fileName, KeyBindings.fileName, PlexConfig.fileName,
        IPTVState.fileName, ChannelPreferences.fileName, IPTVState.overridesFileName,
        "guide.sqlite", "guide.sqlite-wal", "guide.sqlite-shm",
    ]
    /// The custom tile pictures' folder, copied whole.
    static let tileArtFolder = "tile-art"

    /// The seven Keychain accounts (findings A).
    @MainActor static let accounts = [
        PINStore.account, PlexTokenStore.userAccount, PlexTokenStore.serverAccount,
        IPTVSourceStore.playlistAccount, IPTVSourceStore.guideListAccount, IPTVSourceStore.legacyGuideAccount,
        PairedPhoneStore.account,
    ]

    // MARK: - Fixed failure codes (security H-1, L-4)

    /// An existing Dev item that isn't in the login keychain: `failed -25295` (`errSecInvalidKeychain`).
    static let itemNotInLoginKeychain = Int(errSecInvalidKeychain)
    /// An existing Dev item whose access list trusts anything but production and the checked Dev app, or only
    /// the Dev app: `failed -25243` (`errSecNoAccessForItem`). Nothing is written to it.
    static let itemAccessUnexpected = Int(errSecNoAccessForItem)
    /// A production file or `tile-art` that is a symbolic link: `failed 62` (`ELOOP`); production never makes one.
    static let symbolicLink = Int(ELOOP)
    /// A production file that isn't a regular file (or `tile-art` that isn't a folder): `failed 79` (`EFTYPE`).
    static let notARegularFile = Int(EFTYPE)

    // MARK: - Launch arguments

    struct Request: Equatable {
        /// `-syncToDevApp` (Debug builds only); nil: `MMTVL Dev.app` beside this app.
        var devApp: URL?
    }

    /// The sync, when `-syncToDev YES` is among the launch arguments of production. Read from the arguments
    /// themselves, never `UserDefaults`, so a stored default can't turn every launch into a sync.
    static func request(arguments: [String], isDev: Bool = AppVariant.isDev,
                        allowsDevAppPath: Bool = isDebugBuild) -> Request? {
        guard !isDev, let flag = value(of: "-syncToDev", in: arguments),
              ["yes", "true", "1"].contains(flag.lowercased())
        else { return nil }
        var request = Request()
        if allowsDevAppPath, let path = value(of: "-syncToDevApp", in: arguments), path.hasPrefix("/") {
            request.devApp = URL(filePath: path, directoryHint: .isDirectory)
        }
        return request
    }

    #if DEBUG
    static let isDebugBuild = true
    #else
    static let isDebugBuild = false
    #endif

    private static func value(of name: String, in arguments: [String]) -> String? {
        guard let index = arguments.lastIndex(of: name), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    // MARK: - Statuses and the result

    enum Status: Equatable {
        case copied, removed, absent, kept
        case failed(Int)

        /// Exactly what `scripts/variant.zsh`'s `print_sync_result` accepts.
        var text: String {
            switch self {
            case .copied: "copied"
            case .removed: "removed"
            case .absent: "absent"
            case .kept: "kept"
            case .failed(let code): "failed \(code)"
            }
        }

        var isFailure: Bool {
            if case .failed = self { return true }
            return false
        }
    }

    /// A Dev item's delete, when production has no value: `kept` is an item Dev made itself
    /// (`errSecInvalidOwnerEdit`), reported but not an error.
    static func deleteStatus(_ status: OSStatus) -> Status {
        switch status {
        case errSecSuccess: .removed
        case errSecItemNotFound: .absent
        case errSecInvalidOwnerEdit: .kept
        default: .failed(Int(status))
        }
    }

    /// The sync is ok when nothing failed (`kept` is fine).
    static func isOK(files: [String: Status], keychain: [String: Status]) -> Bool {
        !files.values.contains(where: \.isFailure) && !keychain.values.contains(where: \.isFailure)
    }

    /// `sync-result.json`: names and statuses only, never a value.
    struct Result: Encodable, Equatable {
        var ok: Bool
        var date: String
        var version: String
        var build: String
        var files: [String: String]
        var keychain: [String: String]

        init(ok: Bool = false, date: Date, version: String, build: String,
             files: [String: Status] = [:], keychain: [String: Status] = [:]) {
            self.ok = ok
            self.date = ISO8601DateFormatter().string(from: date)
            self.version = version
            self.build = build
            self.files = files.mapValues(\.text)
            self.keychain = keychain.mapValues(\.text)
        }

        func encoded() throws -> Data {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            return try encoder.encode(self)
        }
    }

    // MARK: - The run

    /// Everything a run depends on, so tests can point it at temporary folders and throwaway services.
    struct Context {
        var productionFolder: URL
        var devFolder: URL
        var devApp: URL
        var productionService: String
        var devService: String
        var accounts: [String]
        var version: String
        var build: String
        var now: Date
        /// Why the sync must not run (another copy of MMTVL is running), or nil.
        var refusal: String?
        var checkSignature: (URL) -> OSStatus = { DevSync.checkSignature(of: $0) }
        /// The login keychain, or why the Keychain setup isn't the stock one (security H-1).
        var keychainSetup: () -> KeychainSetup = { DevSync.checkKeychainSetup() }
    }

    /// The real run, from `applicationDidFinishLaunching`. Returns the exit status.
    @MainActor static func run(_ request: Request) -> Int32 {
        let devApp = request.devApp
            ?? Bundle.main.bundleURL.deletingLastPathComponent().appending(path: devAppName, directoryHint: .isDirectory)
        let version = AppVersion.current
        let context = Context(
            productionFolder: URL.applicationSupportDirectory
                .appending(path: AppVariant.supportFolderName(isDev: false), directoryHint: .isDirectory),
            devFolder: URL.applicationSupportDirectory
                .appending(path: AppVariant.supportFolderName(isDev: true), directoryHint: .isDirectory),
            devApp: devApp,
            productionService: AppVariant.keychainService(isDev: false),
            devService: AppVariant.keychainService(isDev: true),
            accounts: accounts,
            version: version.version,
            build: version.build,
            now: Date(),
            refusal: runningConflict())
        return sync(context).status
    }

    /// Step 1: another production MMTVL, or MMTVL Dev, is running.
    @MainActor static func runningConflict() -> String? {
        let me = ProcessInfo.processInfo.processIdentifier
        if NSRunningApplication.runningApplications(withBundleIdentifier: AppVariant.devBundleID).contains(where: { !$0.isTerminated }) {
            return "MMTVL Dev is running"
        }
        if NSRunningApplication.runningApplications(withBundleIdentifier: AppVariant.productionBundleID)
            .contains(where: { $0.processIdentifier != me && !$0.isTerminated }) {
            return "MMTVL is running"
        }
        return nil
    }

    /// Steps 1–5. `result` is what was written to `sync-result.json` (nil: nothing was written).
    static func sync(_ context: Context) -> (status: Int32, result: Result?) {
        var result = Result(date: context.now, version: context.version, build: context.build)
        logger.notice("Sync to MMTVL Dev: started (MMTVL \(context.version, privacy: .public) build \(context.build, privacy: .public))")

        // 1. Refuse while another copy runs.
        if let refusal = context.refusal {
            logger.error("Sync to MMTVL Dev: refused, \(refusal, privacy: .public); nothing copied")
            return (1, writeResultIfFolderExists(result, in: context.devFolder))
        }

        // 2. Find Dev and check its signature.
        guard FileManager.default.fileExists(atPath: context.devApp.path(percentEncoded: false)) else {
            logger.error("Sync to MMTVL Dev: no MMTVL Dev app; nothing copied")
            return (1, nil)
        }
        let signature = context.checkSignature(context.devApp)
        guard signature == errSecSuccess else {
            logger.error("Sync to MMTVL Dev: the Dev app failed the signature check (\(signature, privacy: .public)); nothing copied")
            return (1, writeResultIfFolderExists(result, in: context.devFolder))
        }

        // 3. Dev's folder: a real directory, mode 0700 (security L-4).
        if let code = prepareDevFolder(context.devFolder) {
            logger.error("Sync to MMTVL Dev: Dev's folder isn't a plain folder or can't be made private (\(code, privacy: .public)); nothing copied")
            return (1, nil)
        }

        // The Keychain setup: only the login keychain, in the search list and as the default (security H-1).
        let login: LoginKeychain
        switch context.keychainSetup() {
        case .ready(let keychain):
            login = keychain
        case .refused(let reason):
            logger.error("Sync to MMTVL Dev: refused, the Keychain search list or default isn't the login keychain alone (\(reason, privacy: .public)); nothing copied")
            return (1, writeResult(result, in: context.devFolder) ? result : nil)
        }

        // The files.
        let files = syncFiles(from: context.productionFolder, to: context.devFolder)

        // 4. Keychain.
        let keychain = syncKeychain(accounts: context.accounts, from: context.productionService,
                                    to: context.devService, devApp: context.devApp, login: login,
                                    recheck: context.checkSignature)

        // 5. The result.
        result = Result(ok: isOK(files: files, keychain: keychain), date: context.now, version: context.version,
                        build: context.build, files: files, keychain: keychain)
        for name in files.keys.sorted() {
            logger.notice("Sync to MMTVL Dev: file \(name, privacy: .public) \(files[name]!.text, privacy: .public)")
        }
        for account in keychain.keys.sorted() {
            logger.notice("Sync to MMTVL Dev: account \(account, privacy: .public) \(keychain[account]!.text, privacy: .public)")
        }
        let written = writeResult(result, in: context.devFolder)
        let ok = result.ok && written
        logger.notice("Sync to MMTVL Dev: \(ok ? "ok" : "failed", privacy: .public)")
        return (ok ? 0 : 1, result)
    }

    @discardableResult
    private static func writeResult(_ result: Result, in folder: URL) -> Bool {
        // Like the copies: a new 0600 file, created exclusively without following a link, then renamed into place
        // (a link planted at the name is replaced, never followed).
        let temporary = folder.appending(path: ".\(resultFileName).devsync")
        var code: Int?
        do {
            code = writeExclusive(try result.encoded(), to: temporary)
        } catch {
            code = (error as NSError).code
        }
        if code == nil, Darwin.rename(plainPath(temporary), plainPath(folder.appending(path: resultFileName))) != 0 {
            code = Int(errno)
            unlink(plainPath(temporary))
        }
        guard let code else { return true }
        logger.error("Sync to MMTVL Dev: can't write \(resultFileName, privacy: .public) (\(code, privacy: .public))")
        return false
    }

    /// A refused or failed sync still says so, in a Dev folder that already exists as a real directory; it never
    /// creates one.
    private static func writeResultIfFolderExists(_ result: Result, in folder: URL) -> Result? {
        guard fileType(folder) == S_IFDIR else { return nil }
        return writeResult(result, in: folder) ? result : nil
    }

    // MARK: - 2. The signature

    /// `errSecSuccess` when the app at `url` is validly signed and satisfies `requirement`.
    static func checkSignature(of url: URL, requirement: String = devRequirement) -> OSStatus {
        var code: SecStaticCode?
        var status = SecStaticCodeCreateWithPath(url as CFURL, [], &code)
        guard status == errSecSuccess, let code else { return status == errSecSuccess ? errSecParam : status }
        var compiled: SecRequirement?
        status = SecRequirementCreateWithString(requirement as CFString, [], &compiled)
        guard status == errSecSuccess, let compiled else { return status == errSecSuccess ? errSecParam : status }
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode | kSecCSStrictValidate)
        return SecStaticCodeCheckValidity(code, flags, compiled)
    }

    // MARK: - 3. Dev's folder and the files

    /// The file type bits (`S_IFDIR`, `S_IFREG`, `S_IFLNK`, …) of `url` itself, never following a link; nil when
    /// there is nothing there (or it can't be read).
    private static func fileType(_ url: URL) -> mode_t? {
        var info = stat()
        guard lstat(plainPath(url), &info) == 0 else { return nil }
        return info.st_mode & S_IFMT
    }

    /// The URL's path without a trailing "/": `lstat` and `open(O_NOFOLLOW)` follow a link named "link/".
    static func plainPath(_ url: URL) -> String {
        var path = url.path(percentEncoded: false)
        while path.count > 1, path.hasSuffix("/") { path.removeLast() }
        return path
    }

    /// Dev's folder as a real directory with mode 0700, made if missing (security L-4). Returns an errno on
    /// failure: `ELOOP` for a symbolic link, `ENOTDIR` for anything but a folder. Never follows a link.
    static func prepareDevFolder(_ folder: URL) -> Int? {
        let path = plainPath(folder)
        var info = stat()
        if lstat(path, &info) != 0 {
            guard errno == ENOENT else { return Int(errno) }
            do {
                try FileManager.default.createDirectory(at: folder.deletingLastPathComponent(), withIntermediateDirectories: true)
            } catch {
                return (error as NSError).code
            }
            guard mkdir(path, 0o700) == 0 else { return Int(errno) }
        } else if info.st_mode & S_IFMT == S_IFLNK {
            return Int(ELOOP)
        } else if info.st_mode & S_IFMT != S_IFDIR {
            return Int(ENOTDIR)
        }
        let descriptor = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)
        guard descriptor >= 0 else { return Int(errno) }
        defer { close(descriptor) }
        guard fchmod(descriptor, 0o700) == 0 else { return Int(errno) }
        return nil
    }

    /// Copies every listed file and `tile-art/` from `production` to `dev` (each to a temporary name, then renamed),
    /// removes from `dev` what `production` doesn't have, and changes `settings.json` on the way
    /// (`adjustedSettings`). Never touches another file in either folder, never writes to `production`, and never
    /// follows a symbolic link on either side.
    static func syncFiles(from production: URL, to dev: URL) -> [String: Status] {
        var statuses: [String: Status] = [:]
        for name in fileNames {
            statuses[name] = syncFile(name, from: production, to: dev)
        }
        statuses[tileArtFolder] = syncFolder(tileArtFolder, from: production, to: dev)
        return statuses
    }

    private static func syncFile(_ name: String, from production: URL, to dev: URL) -> Status {
        let source = production.appending(path: name)
        let target = dev.appending(path: name)
        switch fileType(source) {
        case nil: return remove(target)
        case S_IFLNK: return .failed(symbolicLink)
        case S_IFREG: break
        default: return .failed(notARegularFile)
        }
        let temporary = dev.appending(path: ".\(name).devsync")
        do {
            var data = try readNoFollow(source)
            if name == AppSettings.fileName {
                data = try adjustedSettings(data, devSettings: fileType(target) == S_IFREG ? try? readNoFollow(target) : nil)
            }
            if let code = writeExclusive(data, to: temporary) {
                return .failed(code)
            }
            if Darwin.rename(plainPath(temporary), plainPath(target)) != 0 {
                let code = Int(errno)
                unlink(plainPath(temporary))
                return .failed(code)
            }
            return .copied
        } catch {
            return .failed((error as NSError).code)
        }
    }

    /// The file's bytes, refusing a symbolic link (`O_NOFOLLOW`) and anything but a regular file (`EFTYPE`, so
    /// `failed 79`). Opened with `O_NONBLOCK`, so a FIFO swapped in after the `lstat` can't block the open; the
    /// descriptor's own `fstat` then refuses it (security low 3).
    static func readNoFollow(_ url: URL) throws -> Data {
        let descriptor = open(plainPath(url), O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
        guard descriptor >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        var info = stat()
        guard fstat(descriptor, &info) == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        guard info.st_mode & S_IFMT == S_IFREG else { throw POSIXError(.EFTYPE) }
        return try handle.readToEnd() ?? Data()
    }

    /// Writes a new file, mode 0600: a stale one (or a link planted there) is removed first, then the file is
    /// created exclusively without following a link. Returns an errno on failure (the temporary is removed).
    static func writeExclusive(_ data: Data, to url: URL) -> Int? {
        let path = plainPath(url)
        if unlink(path) != 0, errno != ENOENT { return Int(errno) }
        let descriptor = open(path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW, 0o600)
        guard descriptor >= 0 else { return Int(errno) }
        var failure: Int?
        if fchmod(descriptor, 0o600) != 0 { failure = Int(errno) }
        if failure == nil {
            failure = data.withUnsafeBytes { buffer -> Int? in
                var offset = 0
                while offset < buffer.count {
                    let written = write(descriptor, buffer.baseAddress! + offset, buffer.count - offset)
                    if written < 0 {
                        if errno == EINTR { continue }
                        return Int(errno)
                    }
                    offset += written
                }
                return nil
            }
        }
        if close(descriptor) != 0, failure == nil { failure = Int(errno) }
        if failure != nil { unlink(path) }
        return failure
    }

    private static func syncFolder(_ name: String, from production: URL, to dev: URL) -> Status {
        let source = production.appending(path: name, directoryHint: .isDirectory)
        let target = dev.appending(path: name, directoryHint: .isDirectory)
        switch fileType(source) {
        case nil: return remove(target)
        case S_IFLNK: return .failed(symbolicLink)
        case S_IFDIR: break
        default: return .failed(notARegularFile)
        }
        let temporary = dev.appending(path: ".\(name).devsync", directoryHint: .isDirectory)
        let old = dev.appending(path: ".\(name).devsync-old", directoryHint: .isDirectory)
        let manager = FileManager.default
        // `removeItem` deletes a link itself, never what it points to.
        try? manager.removeItem(at: temporary)
        try? manager.removeItem(at: old)
        do {
            try manager.copyItem(at: source, to: temporary)
            if let code = makePrivate(temporary) {
                throw POSIXError(POSIXErrorCode(rawValue: Int32(code)) ?? .EIO)
            }
            let hadOne = fileType(target) != nil
            if hadOne {
                try manager.moveItem(at: target, to: old)
            }
            do {
                try manager.moveItem(at: temporary, to: target)
            } catch {
                if hadOne { try? manager.moveItem(at: old, to: target) }
                throw error
            }
            try? manager.removeItem(at: old)
            return .copied
        } catch {
            try? manager.removeItem(at: temporary)
            return .failed((error as NSError).code)
        }
    }

    /// The copied `tile-art` (security low 4): links inside it (copied as links by `copyItem`) and anything but
    /// files and folders are removed, files become 0600 and folders 0700, the folder itself included. Never follows
    /// a link. Returns an errno on failure.
    static func makePrivate(_ folder: URL) -> Int? {
        let root = plainPath(folder)
        guard let enumerator = FileManager.default.enumerator(atPath: root) else { return Int(ENOENT) }
        var paths: [String] = []
        while let relative = enumerator.nextObject() as? String {
            paths.append(root + "/" + relative)
        }
        // Deepest first, so a removed entry never leaves its children unvisited.
        for path in paths.sorted(by: { $0.count > $1.count }) + [root] {
            var info = stat()
            guard lstat(path, &info) == 0 else { return Int(errno) }
            switch info.st_mode & S_IFMT {
            case S_IFREG:
                guard chmod(path, 0o600) == 0 else { return Int(errno) }
            case S_IFDIR:
                guard chmod(path, 0o700) == 0 else { return Int(errno) }
            default:
                guard unlink(path) == 0 else { return Int(errno) }
            }
        }
        return nil
    }

    private static func remove(_ url: URL) -> Status {
        guard fileType(url) != nil else { return .absent }
        do {
            try FileManager.default.removeItem(at: url)
            return .removed
        } catch {
            return .failed((error as NSError).code)
        }
    }

    /// Production's `settings.json` as Dev gets it: `launchAtLogin` false (Dev is never a login item), and
    /// `castDeviceID` Dev's own when it has one, else removed (Dev makes its own at launch, so phones list two
    /// devices rather than one that changes its name). Every other key is production's, unchanged.
    /// Throws when production's file isn't a JSON object (then it isn't copied).
    static func adjustedSettings(_ production: Data, devSettings: Data?) throws -> Data {
        guard var object = try JSONSerialization.jsonObject(with: production) as? [String: Any] else {
            throw CocoaError(.propertyListReadCorrupt)
        }
        object["launchAtLogin"] = false
        if let devSettings,
           let dev = try? JSONSerialization.jsonObject(with: devSettings) as? [String: Any],
           let castDeviceID = dev["castDeviceID"] as? String, !castDeviceID.isEmpty {
            object["castDeviceID"] = castDeviceID
        } else {
            object.removeValue(forKey: "castDeviceID")
        }
        return try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
    }

    // MARK: - The Keychain setup (security H-1)

    /// The user's login keychain, opened by its fixed path, so no search list or default can stand in for it.
    struct LoginKeychain {
        let keychain: SecKeychain
        let path: String
    }

    enum KeychainSetup {
        case ready(LoginKeychain)
        /// Why not (a fixed text, never a path).
        case refused(String)
    }

    /// `~/Library/Keychains/login.keychain-db`, with the home folder from the user database (not `$HOME`).
    static func loginKeychainPath() -> String? {
        guard let entry = getpwuid(getuid()), let home = entry.pointee.pw_dir else { return nil }
        return URL(filePath: String(cString: home), directoryHint: .isDirectory)
            .appending(path: "Library/Keychains/login.keychain-db").path(percentEncoded: false)
    }

    /// Opens the login keychain by its path (`SecKeychainOpen` doesn't add it anywhere) and checks it exists
    /// (`SecKeychainGetStatus`). Chosen over `SecKeychainCopyDomainDefault`, which is the very setting an attacker
    /// would change; the tripwire then checks the search list and default against this path.
    static func openLoginKeychain() -> (LoginKeychain?, OSStatus) {
        guard let path = loginKeychainPath(), fileType(URL(filePath: path)) == S_IFREG else {
            return (nil, errSecNoSuchKeychain)
        }
        var keychain: SecKeychain?
        var status = SecKeychainOpen(path, &keychain)
        guard status == errSecSuccess, let keychain else { return (nil, status == errSecSuccess ? errSecParam : status) }
        var keychainStatus = SecKeychainStatus()
        status = SecKeychainGetStatus(keychain, &keychainStatus)
        guard status == errSecSuccess else { return (nil, status) }
        return (LoginKeychain(keychain: keychain, path: path), errSecSuccess)
    }

    /// The keychain's file path, standardized.
    static func path(of keychain: SecKeychain) -> String? {
        var length: UInt32 = UInt32(PATH_MAX) + 1
        var buffer = [CChar](repeating: 0, count: Int(length))
        guard SecKeychainGetPath(keychain, &length, &buffer) == errSecSuccess else { return nil }
        return standardized(String(cString: buffer))
    }

    private static func standardized(_ path: String) -> String {
        (path as NSString).standardizingPath
    }

    /// The stock setup, as on this Mac (macOS 27.2.1, 2026-12-05): the user domain's search list is the login
    /// keychain alone (the System keychain is in the system domain's list, not the user's), and the default is
    /// the login keychain.
    static func isStockKeychainSetup(searchList: [String], defaultKeychain: String?, login: String) -> Bool {
        let login = standardized(login)
        return searchList.map(standardized) == [login] && defaultKeychain.map(standardized) == login
    }

    /// The tripwire: the login keychain when the user's search list and default are the stock ones, else a
    /// refusal. Every status is checked.
    static func checkKeychainSetup() -> KeychainSetup {
        let (opened, openStatus) = openLoginKeychain()
        guard let login = opened else { return .refused("no login keychain, \(openStatus)") }
        var list: CFArray?
        let listStatus = SecKeychainCopyDomainSearchList(.user, &list)
        guard listStatus == errSecSuccess, let keychains = list as? [SecKeychain] else {
            return .refused("no search list, \(listStatus)")
        }
        var defaultKeychain: SecKeychain?
        let defaultStatus = SecKeychainCopyDefault(&defaultKeychain)
        guard defaultStatus == errSecSuccess, let defaultKeychain else {
            return .refused("no default keychain, \(defaultStatus)")
        }
        let paths = keychains.map { path(of: $0) ?? "" }
        guard isStockKeychainSetup(searchList: paths, defaultKeychain: path(of: defaultKeychain), login: login.path) else {
            return .refused("\(paths.count) keychains in the search list")
        }
        return .ready(login)
    }

    // MARK: - 4. Keychain

    /// One entry of an item's access list: its authorizations, and the applications it trusts (nil: any).
    struct ACLEntry: Equatable {
        var authorizations: [String]
        var applications: [Data]?
    }

    /// Whether an existing Dev item's access is one the sync made (it trusts production and the Dev app) or one
    /// Dev made itself (it trusts only Dev). Entries that only allow encrypting (anyone may set the data),
    /// integrity or the partition list may trust any app; every other entry must name only production or Dev, and
    /// the apps that may decrypt must be exactly {production, Dev} or {Dev}. Trusted applications are compared by
    /// `SecTrustedApplicationCopyData` (the app's path), as made for the two apps now.
    static func accessIsExpected(_ entries: [ACLEntry], production: Data, dev: Data) -> Bool {
        let openToAny: Set<String> = [
            kSecACLAuthorizationEncrypt as String, kSecACLAuthorizationIntegrity as String,
            kSecACLAuthorizationPartitionID as String,
        ]
        var decrypters = Set<Data>()
        var sawDecrypt = false
        for entry in entries {
            if Set(entry.authorizations).isSubset(of: openToAny) { continue }
            guard let applications = entry.applications,
                  applications.allSatisfy({ $0 == production || $0 == dev })
            else { return false }
            if entry.authorizations.contains(kSecACLAuthorizationDecrypt as String)
                || entry.authorizations.contains(kSecACLAuthorizationAny as String) {
                sawDecrypt = true
                decrypters.formUnion(applications)
            }
        }
        return sawDecrypt && (decrypters == [production, dev] || decrypters == [dev])
    }

    /// The item's access list, as `ACLEntry`s.
    static func aclEntries(of item: SecKeychainItem) -> ([ACLEntry]?, OSStatus) {
        var access: SecAccess?
        var status = SecKeychainItemCopyAccess(item, &access)
        guard status == errSecSuccess, let access else { return (nil, status == errSecSuccess ? errSecParam : status) }
        var list: CFArray?
        status = SecAccessCopyACLList(access, &list)
        guard status == errSecSuccess, let acls = list as? [SecACL] else {
            return (nil, status == errSecSuccess ? errSecParam : status)
        }
        var entries: [ACLEntry] = []
        for acl in acls {
            let authorizations = SecACLCopyAuthorizations(acl) as? [String] ?? []
            var applicationList: CFArray?
            var description: CFString?
            var selector = SecKeychainPromptSelector()
            status = SecACLCopyContents(acl, &applicationList, &description, &selector)
            guard status == errSecSuccess else { return (nil, status) }
            var applications: [Data]?
            if let trusted = applicationList as? [SecTrustedApplication] {
                var datas: [Data] = []
                for application in trusted {
                    var data: CFData?
                    status = SecTrustedApplicationCopyData(application, &data)
                    guard status == errSecSuccess, let data else { return (nil, status == errSecSuccess ? errSecParam : status) }
                    datas.append(data as Data)
                }
                applications = datas
            }
            entries.append(ACLEntry(authorizations: authorizations, applications: applications))
        }
        return (entries, errSecSuccess)
    }

    /// Production (this app) and the Dev app as trusted applications, made once per sync.
    private struct Trust {
        let production: SecTrustedApplication
        let dev: SecTrustedApplication
        let productionData: Data
        let devData: Data
    }

    /// Makes the two trusted applications, then checks the Dev app's signature again on the same path (security
    /// L-1: the app must still be the one checked in step 2 after its trusted application was made).
    private static func makeTrust(devApp: URL, recheck: (URL) -> OSStatus) -> (Trust?, OSStatus) {
        var me: SecTrustedApplication?
        var status = SecTrustedApplicationCreateFromPath(nil, &me)
        guard status == errSecSuccess, let me else { return (nil, status == errSecSuccess ? errSecParam : status) }
        var dev: SecTrustedApplication?
        status = SecTrustedApplicationCreateFromPath(plainPath(devApp), &dev)
        guard status == errSecSuccess, let dev else { return (nil, status == errSecSuccess ? errSecParam : status) }
        status = recheck(devApp)
        guard status == errSecSuccess else { return (nil, status) }
        var meData: CFData?
        status = SecTrustedApplicationCopyData(me, &meData)
        guard status == errSecSuccess, let meData else { return (nil, status == errSecSuccess ? errSecParam : status) }
        var devData: CFData?
        status = SecTrustedApplicationCopyData(dev, &devData)
        guard status == errSecSuccess, let devData else { return (nil, status == errSecSuccess ? errSecParam : status) }
        return (Trust(production: me, dev: dev, productionData: meData as Data, devData: devData as Data), errSecSuccess)
    }

    /// For each account, in the login keychain only (`kSecMatchSearchList`, `kSecUseKeychain`): production's value
    /// present → Dev's item checked (in the login keychain, the expected access) and updated, or added with an
    /// access that trusts this app and `devApp` (findings B); absent → Dev's item deleted (`deleteStatus`).
    /// Never changes an item under `production`.
    static func syncKeychain(accounts: [String], from production: String, to dev: String, devApp: URL,
                             login: LoginKeychain,
                             recheck: (URL) -> OSStatus = { DevSync.checkSignature(of: $0) }) -> [String: Status] {
        var statuses: [String: Status] = [:]
        var trust: (Trust?, OSStatus)?
        for account in accounts {
            var read = query(account: account, service: production, login: login)
            read[kSecReturnData as String] = true
            read[kSecMatchLimit as String] = kSecMatchLimitOne
            var found: CFTypeRef?
            let readStatus = SecItemCopyMatching(read as CFDictionary, &found)
            switch readStatus {
            case errSecSuccess:
                guard let data = found as? Data else {
                    statuses[account] = .failed(Int(errSecDecode))
                    continue
                }
                if trust == nil { trust = makeTrust(devApp: devApp, recheck: recheck) }
                guard let made = trust?.0 else {
                    statuses[account] = .failed(Int(trust?.1 ?? errSecParam))
                    continue
                }
                statuses[account] = copy(data, account: account, to: dev, login: login, trust: made)
            case errSecItemNotFound:
                statuses[account] = deleteStatus(SecItemDelete(query(account: account, service: dev, login: login) as CFDictionary))
            default:
                statuses[account] = .failed(Int(readStatus))
            }
        }
        return statuses
    }

    private static func copy(_ data: Data, account: String, to dev: String, login: LoginKeychain, trust: Trust) -> Status {
        var lookup = query(account: account, service: dev, login: login)
        lookup[kSecReturnRef as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var found: CFTypeRef?
        let lookupStatus = SecItemCopyMatching(lookup as CFDictionary, &found)
        switch lookupStatus {
        case errSecSuccess:
            guard let found, CFGetTypeID(found) == SecKeychainItemGetTypeID() else { return .failed(Int(errSecDecode)) }
            let item = found as! SecKeychainItem   // swiftlint:disable:this force_cast
            var itemKeychain: SecKeychain?
            let keychainStatus = SecKeychainItemCopyKeychain(item, &itemKeychain)
            guard keychainStatus == errSecSuccess, let itemKeychain else { return .failed(Int(keychainStatus)) }
            guard path(of: itemKeychain) == standardized(login.path) else { return .failed(itemNotInLoginKeychain) }
            let (entries, aclStatus) = aclEntries(of: item)
            guard let entries else { return .failed(Int(aclStatus)) }
            guard accessIsExpected(entries, production: trust.productionData, dev: trust.devData) else {
                return .failed(itemAccessUnexpected)
            }
            // Exactly the item checked.
            let match: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecMatchItemList as String: [item],
                kSecMatchSearchList as String: [login.keychain],
            ]
            let updateStatus = SecItemUpdate(match as CFDictionary, [kSecValueData as String: data] as CFDictionary)
            return updateStatus == errSecSuccess ? .copied : .failed(Int(updateStatus))
        case errSecItemNotFound:
            var access: SecAccess?
            let accessStatus = SecAccessCreate(AppVariant.displayName(isDev: true) as CFString,
                                               [trust.production, trust.dev] as CFArray, &access)
            guard accessStatus == errSecSuccess, let access else {
                return .failed(Int(accessStatus == errSecSuccess ? errSecParam : accessStatus))
            }
            var add = query(account: account, service: dev, login: nil)
            add[kSecValueData as String] = data
            add[kSecAttrAccess as String] = access
            add[kSecUseKeychain as String] = login.keychain
            let addStatus = SecItemAdd(add as CFDictionary, nil)
            return addStatus == errSecSuccess ? .copied : .failed(Int(addStatus))
        default:
            return .failed(Int(lookupStatus))
        }
    }

    /// Class, service and account; with `login`, searched in the login keychain alone.
    private static func query(account: String, service: String, login: LoginKeychain?) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        if let login {
            query[kSecMatchSearchList as String] = [login.keychain]
        }
        return query
    }
}
