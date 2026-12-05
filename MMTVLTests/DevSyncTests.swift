import Foundation
import Security
import Testing
@testable import MMTVL

/// M17 L7: production copies its setup to MMTVL Dev. File work on temporary folders; Keychain work on throwaway
/// services, removed afterwards.
struct DevSyncTests {
    // MARK: - Helpers

    /// A temporary production folder and Dev folder, removed by `cleanUp()`.
    private struct Folders {
        let root: URL
        let production: URL
        let dev: URL

        init() throws {
            root = FileManager.default.temporaryDirectory
                .appending(path: "DevSyncTests-\(UUID().uuidString)", directoryHint: .isDirectory)
            production = root.appending(path: "MMTVL", directoryHint: .isDirectory)
            dev = root.appending(path: "MMTVL Dev", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: production, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: dev, withIntermediateDirectories: true)
        }

        func write(_ text: String, _ name: String, in folder: URL) throws {
            let url = folder.appending(path: name)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(text.utf8).write(to: url)
        }

        func read(_ name: String, in folder: URL) -> String? {
            (try? Data(contentsOf: folder.appending(path: name))).map { String(decoding: $0, as: UTF8.self) }
        }

        func exists(_ name: String, in folder: URL) -> Bool {
            FileManager.default.fileExists(atPath: folder.appending(path: name).path(percentEncoded: false))
        }

        func cleanUp() {
            try? FileManager.default.removeItem(at: root)
        }
    }

    private func object(_ data: Data) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func settingsObject(in folder: URL) throws -> [String: Any] {
        try object(Data(contentsOf: folder.appending(path: AppSettings.fileName)))
    }

    private static let productionSettings = """
        {"castDeviceID": "prod-cast-id", "launchAtLogin": true, "kioskLock": true, "phoneRemotePort": 8765,
         "glassStyle": "frosted", "receiverBrand": "pioneer", "youtubeUserAgent": "UA/1.0 (x/y)",
         "automaticUpdates": "atNight", "teamMatchInitials": false}
        """

    // MARK: - Files

    @Test func copiesEveryListedFileAndTileArt() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        for name in DevSync.fileNames {
            try folders.write(name == AppSettings.fileName ? "{}" : "contents of \(name)", name, in: folders.production)
        }
        try folders.write("png-1", "tile-art/plex.png", in: folders.production)
        try folders.write("png-2", "tile-art/youtube.jpg", in: folders.production)
        try folders.write("dev's old picture", "tile-art/old.png", in: folders.dev)

        let statuses = DevSync.syncFiles(from: folders.production, to: folders.dev)

        for name in DevSync.fileNames {
            #expect(statuses[name] == .copied, "\(name)")
            if name != AppSettings.fileName {
                #expect(folders.read(name, in: folders.dev) == "contents of \(name)", "\(name)")
            }
        }
        #expect(statuses[DevSync.tileArtFolder] == .copied)
        #expect(folders.read("tile-art/plex.png", in: folders.dev) == "png-1")
        #expect(folders.read("tile-art/youtube.jpg", in: folders.dev) == "png-2")
        #expect(!folders.exists("tile-art/old.png", in: folders.dev))
        #expect(statuses.count == DevSync.fileNames.count + 1)
        // No temporary names left behind, and production's folder is untouched.
        let devNames = try FileManager.default.contentsOfDirectory(atPath: folders.dev.path(percentEncoded: false))
        #expect(!devNames.contains { $0.hasPrefix(".") })
        #expect(folders.read("launch-items.json", in: folders.production) == "contents of launch-items.json")
        let productionNames = try FileManager.default.contentsOfDirectory(atPath: folders.production.path(percentEncoded: false))
        #expect(Set(productionNames) == Set(DevSync.fileNames + ["tile-art"]))
    }

    @Test func removesFilesProductionNoLongerHas() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        try folders.write("db", "guide.sqlite", in: folders.production)
        try folders.write("db", "guide.sqlite", in: folders.dev)
        try folders.write("stale wal", "guide.sqlite-wal", in: folders.dev)
        try folders.write("stale shm", "guide.sqlite-shm", in: folders.dev)
        try folders.write("{}", "plex.json", in: folders.dev)
        try folders.write("png", "tile-art/plex.png", in: folders.dev)
        try folders.write("Dev's own", "unlisted.txt", in: folders.dev)

        let statuses = DevSync.syncFiles(from: folders.production, to: folders.dev)

        #expect(statuses["guide.sqlite"] == .copied)
        #expect(statuses["guide.sqlite-wal"] == .removed)
        #expect(statuses["guide.sqlite-shm"] == .removed)
        #expect(statuses["plex.json"] == .removed)
        #expect(statuses[DevSync.tileArtFolder] == .removed)
        #expect(statuses["settings.json"] == .absent)
        #expect(!folders.exists("guide.sqlite-wal", in: folders.dev))
        #expect(!folders.exists("plex.json", in: folders.dev))
        #expect(!folders.exists("tile-art", in: folders.dev))
        // Files that aren't on the list are none of the sync's business.
        #expect(folders.read("unlisted.txt", in: folders.dev) == "Dev's own")
    }

    @Test func neverCopiesTheRelaunchMarkerOrBackups() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        try folders.write("{\"poweredOff\": true}", UpdateRelaunchMarker.fileName, in: folders.production)
        try folders.write("corrupt", "settings.json.bak", in: folders.production)
        try folders.write("corrupt", "launch-items.json.bak", in: folders.production)
        try folders.write("[]", "launch-items.json", in: folders.production)

        let statuses = DevSync.syncFiles(from: folders.production, to: folders.dev)

        #expect(!DevSync.fileNames.contains(UpdateRelaunchMarker.fileName))
        #expect(!DevSync.fileNames.contains { $0.hasSuffix(".bak") })
        #expect(!folders.exists(UpdateRelaunchMarker.fileName, in: folders.dev))
        #expect(!folders.exists("settings.json.bak", in: folders.dev))
        #expect(!folders.exists("launch-items.json.bak", in: folders.dev))
        #expect(statuses[UpdateRelaunchMarker.fileName] == nil)
        #expect(statuses.keys.allSatisfy { !$0.hasSuffix(".bak") })
        #expect(folders.read("launch-items.json", in: folders.dev) == "[]")
    }

    // MARK: - settings.json

    @Test func turnsOffLaunchAtLogin() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        try folders.write(Self.productionSettings, AppSettings.fileName, in: folders.production)

        let statuses = DevSync.syncFiles(from: folders.production, to: folders.dev)

        #expect(statuses[AppSettings.fileName] == .copied)
        let dev = try settingsObject(in: folders.dev)
        #expect(dev["launchAtLogin"] as? Bool == false)
        // Also when production never set it.
        let adjusted = try object(DevSync.adjustedSettings(Data("{}".utf8), devSettings: nil))
        #expect(adjusted["launchAtLogin"] as? Bool == false)
        // And Dev's settings decode with it off.
        let decoded = try JSONDecoder().decode(AppSettings.self, from: Data(contentsOf: folders.dev.appending(path: AppSettings.fileName)))
        #expect(decoded.launchAtLogin == false)
        // Production's own file still says true.
        #expect(try settingsObject(in: folders.production)["launchAtLogin"] as? Bool == true)
    }

    @Test func keepsDevsOwnCastDeviceID() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        try folders.write(Self.productionSettings, AppSettings.fileName, in: folders.production)
        try folders.write("{\"castDeviceID\": \"dev-cast-id\", \"launchAtLogin\": false}", AppSettings.fileName, in: folders.dev)

        _ = DevSync.syncFiles(from: folders.production, to: folders.dev)

        #expect(try settingsObject(in: folders.dev)["castDeviceID"] as? String == "dev-cast-id")
        #expect(try settingsObject(in: folders.production)["castDeviceID"] as? String == "prod-cast-id")
    }

    @Test func dropsCastDeviceIDWhenDevHasNone() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        try folders.write(Self.productionSettings, AppSettings.fileName, in: folders.production)

        _ = DevSync.syncFiles(from: folders.production, to: folders.dev)
        #expect(try settingsObject(in: folders.dev)["castDeviceID"] == nil)

        // A Dev file without one, or an unreadable one, counts as none.
        for devText in ["{\"glassStyle\": \"solid\"}", "not json", "{\"castDeviceID\": \"\"}"] {
            let adjusted = try object(DevSync.adjustedSettings(Data(Self.productionSettings.utf8),
                                                               devSettings: Data(devText.utf8)))
            #expect(adjusted["castDeviceID"] == nil, "\(devText)")
        }
    }

    @Test func leavesEverythingElseInSettingsAlone() throws {
        let production = try object(Data(Self.productionSettings.utf8))
        let adjusted = try object(DevSync.adjustedSettings(Data(Self.productionSettings.utf8),
                                                           devSettings: Data("{\"castDeviceID\": \"dev-cast-id\", \"glassStyle\": \"solid\"}".utf8)))
        let changed: Set<String> = ["launchAtLogin", "castDeviceID"]
        let productionRest = production.filter { !changed.contains($0.key) }
        let adjustedRest = adjusted.filter { !changed.contains($0.key) }
        #expect(NSDictionary(dictionary: productionRest).isEqual(to: adjustedRest))
        #expect(adjusted["glassStyle"] as? String == "frosted")   // production's, not Dev's
        #expect(adjusted["teamMatchInitials"] as? Bool == false)
        #expect(adjusted["phoneRemotePort"] as? Int == 8765)

        // A settings file that isn't a JSON object isn't copied.
        let folders = try Folders()
        defer { folders.cleanUp() }
        try folders.write("[1, 2]", AppSettings.fileName, in: folders.production)
        try folders.write("{\"glassStyle\": \"solid\"}", AppSettings.fileName, in: folders.dev)
        let statuses = DevSync.syncFiles(from: folders.production, to: folders.dev)
        #expect(statuses[AppSettings.fileName]?.isFailure == true)
        #expect(folders.read(AppSettings.fileName, in: folders.dev) == "{\"glassStyle\": \"solid\"}")
    }

    // MARK: - The result

    @Test func resultNamesAccountsAndStatusesOnly() throws {
        let secrets = ["1234", "plex-user-token-SECRET", "https://iptv.example/get.php?username=u&password=hunter2",
                       "hunter2", "[{\"name\":\"Phone\",\"tokenHash\":\"abc123secret\"}]"]
        let result = DevSync.Result(
            ok: false, date: Date(timeIntervalSince1970: 1_796_465_730), version: "1.4.1", build: "53",
            files: ["settings.json": .copied, "guide.sqlite-wal": .removed, "plex.json": .absent,
                    "tile-art": .copied, "epg-overrides.json": .failed(513)],
            keychain: ["launcher-pin": .copied, "plex-token": .removed, "plex-server-token": .absent,
                       "iptv-guide-url": .kept, "iptv-playlist-url": .failed(-25293)])
        let json = String(decoding: try result.encoded(), as: UTF8.self)
        for secret in secrets {
            #expect(!json.contains(secret))
        }

        // Exactly what `scripts/variant.zsh`'s `print_sync_result` accepts.
        let parsed = try object(Data(json.utf8))
        #expect(Set(parsed.keys) == ["ok", "date", "version", "build", "files", "keychain"])
        #expect(parsed["ok"] as? Bool == false)
        #expect(json.contains("\"ok\" : false"))   // a JSON boolean, not a string or number
        let date = try #require(parsed["date"] as? String)
        #expect(date == "2026-12-05T10:15:30Z")
        #expect(date.wholeMatch(of: /[0-9][0-9T:.+Z-]{0,39}/) != nil)
        #expect((parsed["version"] as? String)?.wholeMatch(of: /[0-9]{1,4}(\.[0-9]{1,4}){0,3}/) != nil)
        #expect((parsed["build"] as? String)?.wholeMatch(of: /[0-9]{1,9}/) != nil)
        for section in ["files", "keychain"] {
            let entries = try #require(parsed[section] as? [String: String])
            #expect(!entries.isEmpty)
            for (name, status) in entries {
                #expect(name.wholeMatch(of: /[A-Za-z0-9][A-Za-z0-9._\/-]{0,63}/) != nil, "\(name)")
                #expect(status.wholeMatch(of: /copied|removed|absent|kept|failed -?[0-9]{1,10}/) != nil, "\(status)")
            }
        }
        // Every real name the sync can write is plain.
        for name in DevSync.fileNames + [DevSync.tileArtFolder] + DevSync.accounts {
            #expect(name.wholeMatch(of: /[A-Za-z0-9][A-Za-z0-9._\/-]{0,63}/) != nil, "\(name)")
        }
        #expect(DevSync.Status.failed(Int(errSecInvalidOwnerEdit)).text == "failed -25244")
        #expect(DevSync.accounts.count == 7)
    }

    // MARK: - The run

    private func context(_ folders: Folders, devApp: URL, refusal: String? = nil,
                         signature: OSStatus = errSecSuccess, services: (String, String)) -> DevSync.Context {
        DevSync.Context(productionFolder: folders.production, devFolder: folders.dev, devApp: devApp,
                        productionService: services.0, devService: services.1, accounts: ["test-account"],
                        version: "1.4.1", build: "53", now: Date(), refusal: refusal,
                        checkSignature: { _ in signature })
    }

    private func login() throws -> DevSync.LoginKeychain {
        try #require(DevSync.openLoginKeychain().0)
    }

    private func throwawayServices() -> (String, String) {
        let id = UUID().uuidString
        return ("dev.mmtvl.launcher.tests.devsync-prod-\(id)", "dev.mmtvl.launcher.tests.devsync-dev-\(id)")
    }

    @Test func aMissingDevAppCopiesNothing() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        let services = throwawayServices()
        defer {
            try? Keychain.remove(account: "test-account", service: services.0)
            try? Keychain.remove(account: "test-account", service: services.1)
        }
        try folders.write("[]", "launch-items.json", in: folders.production)
        try Keychain.set("made-up-secret", account: "test-account", service: services.0)
        try FileManager.default.removeItem(at: folders.dev)
        let missingApp = folders.root.appending(path: "MMTVL Dev.app", directoryHint: .isDirectory)

        let outcome = DevSync.sync(context(folders, devApp: missingApp, services: services))

        #expect(outcome.status == 1)
        #expect(outcome.result == nil)
        #expect(!FileManager.default.fileExists(atPath: folders.dev.path(percentEncoded: false)))
        #expect(try Keychain.string(account: "test-account", service: services.1) == nil)
    }

    @Test func aRefusedOrUnsignedSyncCopiesNothingButSaysSo() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        let services = throwawayServices()
        defer {
            try? Keychain.remove(account: "test-account", service: services.0)
            try? Keychain.remove(account: "test-account", service: services.1)
        }
        try folders.write("[]", "launch-items.json", in: folders.production)
        try Keychain.set("made-up-secret", account: "test-account", service: services.0)
        let devApp = folders.root.appending(path: "MMTVL Dev.app", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: devApp, withIntermediateDirectories: true)

        for ctx in [context(folders, devApp: devApp, refusal: "MMTVL Dev is running", services: services),
                    context(folders, devApp: devApp, signature: errSecCSReqFailed, services: services)] {
            let outcome = DevSync.sync(ctx)
            #expect(outcome.status == 1)
            #expect(outcome.result?.ok == false)
            #expect(outcome.result?.files.isEmpty == true)
            #expect(!folders.exists("launch-items.json", in: folders.dev))
            #expect(try Keychain.string(account: "test-account", service: services.1) == nil)
            let written = try object(Data(contentsOf: folders.dev.appending(path: DevSync.resultFileName)))
            #expect(written["ok"] as? Bool == false)
        }
        // The real check refuses an app that isn't MMTVL Dev.
        #expect(DevSync.checkSignature(of: URL(filePath: "/System/Applications/Calculator.app")) != errSecSuccess)
        #expect(DevSync.checkSignature(of: devApp) != errSecSuccess)
    }

    @Test func keychainCopiesUpdatesAndRemovesOnThrowawayServices() throws {
        let services = throwawayServices()
        let accounts = ["a-present", "b-absent", "c-gone"]
        defer {
            for account in accounts {
                try? Keychain.remove(account: account, service: services.0)
                try? Keychain.remove(account: account, service: services.1)
            }
        }
        // The test host stands in for the Dev app (it must exist for the access).
        let devApp = Bundle.main.bundleURL
        try Keychain.set("made-up-value-1", account: "a-present", service: services.0)
        try Keychain.set("stale", account: "c-gone", service: services.1)

        var statuses = DevSync.syncKeychain(accounts: accounts, from: services.0, to: services.1, devApp: devApp, login: try login(), recheck: { _ in errSecSuccess })
        #expect(statuses == ["a-present": .copied, "b-absent": .absent, "c-gone": .removed])
        #expect(try Keychain.string(account: "a-present", service: services.1) == "made-up-value-1")
        #expect(try Keychain.string(account: "c-gone", service: services.1) == nil)

        // A second run updates the item in place; production's items are never changed.
        try Keychain.set("made-up-value-2", account: "a-present", service: services.0)
        statuses = DevSync.syncKeychain(accounts: accounts, from: services.0, to: services.1, devApp: devApp, login: try login(), recheck: { _ in errSecSuccess })
        #expect(statuses["a-present"] == .copied)
        #expect(try Keychain.string(account: "a-present", service: services.1) == "made-up-value-2")
        #expect(try Keychain.string(account: "a-present", service: services.0) == "made-up-value-2")

        // A Dev app that isn't there: the item isn't added.
        try Keychain.remove(account: "a-present", service: services.1)
        let missing = URL(filePath: "/nonexistent/MMTVL Dev.app")
        statuses = DevSync.syncKeychain(accounts: ["a-present"], from: services.0, to: services.1, devApp: missing,
                                           login: try login(), recheck: { _ in errSecSuccess })
        #expect(statuses["a-present"]?.isFailure == true)
        #expect(try Keychain.string(account: "a-present", service: services.1) == nil)
    }

    // MARK: - Launch arguments

    @Test func onlyProductionSyncsAndOnlyWhenAsked() {
        let sync = ["/x/MMTVL", "-syncToDev", "YES"]
        #expect(DevSync.request(arguments: sync, isDev: false, allowsDevAppPath: false) == DevSync.Request())
        #expect(DevSync.request(arguments: sync, isDev: true, allowsDevAppPath: true) == nil)
        #expect(DevSync.request(arguments: ["/x/MMTVL", "-windowed", "YES"], isDev: false) == nil)
        #expect(DevSync.request(arguments: ["/x/MMTVL", "-syncToDev", "NO"], isDev: false) == nil)
        #expect(DevSync.request(arguments: ["/x/MMTVL", "-syncToDev"], isDev: false) == nil)
        let withApp = sync + ["-syncToDevApp", "/b/MMTVL Dev.app"]
        #expect(DevSync.request(arguments: withApp, isDev: false, allowsDevAppPath: true)?.devApp?.path(percentEncoded: false)
            .hasPrefix("/b/MMTVL Dev.app") == true)
        #expect(DevSync.request(arguments: withApp, isDev: false, allowsDevAppPath: false)?.devApp == nil)
        #expect(DevSync.request(arguments: sync + ["-syncToDevApp", "relative.app"], isDev: false,
                                allowsDevAppPath: true)?.devApp == nil)
    }
}

// MARK: - Security fix round (H-1, L-1 … L-4)

extension DevSyncTests {
    /// A keychain file in a temporary folder, never added to the search list or made the default (SecKeychainCreate
    /// adds only the login or System keychain to the list; StorageManager.cpp). Removed by deleting its file:
    /// `SecKeychainDelete` would rewrite the user's search-list preferences even when the keychain isn't in it.
    private struct TemporaryKeychain {
        let folder: URL
        let keychain: SecKeychain

        init() throws {
            folder = FileManager.default.temporaryDirectory
                .appending(path: "DevSyncTests-kc-\(UUID().uuidString)", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let path = folder.appending(path: "planted.keychain-db").path(percentEncoded: false)
            let password = "devsync-test"
            var keychain: SecKeychain?
            let status = SecKeychainCreate(path, UInt32(password.utf8.count), password, false, nil, &keychain)
            try #require(status == errSecSuccess)
            self.keychain = try #require(keychain)
        }

        func data(account: String, service: String) -> Data? {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                kSecAttrAccount as String: account, kSecMatchSearchList as String: [keychain],
                kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne,
            ]
            var found: CFTypeRef?
            guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess else { return nil }
            return found as? Data
        }

        func count(service: String) -> Int {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                kSecMatchSearchList as String: [keychain], kSecReturnAttributes as String: true,
                kSecMatchLimit as String: kSecMatchLimitAll,
            ]
            var found: CFTypeRef?
            guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess else { return 0 }
            return (found as? [Any])?.count ?? 0
        }

        func remove() {
            try? FileManager.default.removeItem(at: folder)
        }
    }

    private func searchListPaths() -> [String] {
        var list: CFArray?
        guard SecKeychainCopyDomainSearchList(.user, &list) == errSecSuccess else { return [] }
        return ((list as? [SecKeychain]) ?? []).compactMap { DevSync.path(of: $0) }
    }

    @Test func neverWritesIntoAKeychainOutsideTheLogin() throws {
        let listBefore = searchListPaths()
        let planted = try TemporaryKeychain()
        defer { planted.remove() }
        let services = throwawayServices()
        defer {
            try? Keychain.remove(account: "test-account", service: services.0)
            try? Keychain.remove(account: "test-account", service: services.1)
        }
        // The attacker's item, for Dev's service, in a keychain whose password they know.
        let plantedData = Data("planted-by-someone-else".utf8)
        let add: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: services.1,
            kSecAttrAccount as String: "test-account", kSecValueData as String: plantedData,
            kSecUseKeychain as String: planted.keychain,
        ]
        try #require(SecItemAdd(add as CFDictionary, nil) == errSecSuccess)
        try Keychain.set("made-up-secret", account: "test-account", service: services.0)

        let statuses = DevSync.syncKeychain(accounts: ["test-account"], from: services.0, to: services.1,
                                            devApp: Bundle.main.bundleURL, login: try login(), recheck: { _ in errSecSuccess })

        #expect(statuses["test-account"] == .copied)
        #expect(planted.data(account: "test-account", service: services.1) == plantedData)
        #expect(planted.count(service: services.1) == 1)
        #expect(planted.count(service: services.0) == 0)
        // The copy went to the login keychain.
        #expect(try Keychain.string(account: "test-account", service: services.1) == "made-up-secret")
        // The user's search list never changed.
        #expect(searchListPaths() == listBefore)
    }

    @Test func anItemWithAnotherAccessListIsNotWritten() throws {
        let services = throwawayServices()
        defer {
            try? Keychain.remove(account: "test-account", service: services.0)
            try? Keychain.remove(account: "test-account", service: services.1)
        }
        let login = try login()
        // A Dev item that also trusts another app (one this test can still read, so no prompt).
        var me: SecTrustedApplication?
        var other: SecTrustedApplication?
        try #require(SecTrustedApplicationCreateFromPath(nil, &me) == errSecSuccess)
        try #require(SecTrustedApplicationCreateFromPath("/System/Applications/Calculator.app", &other) == errSecSuccess)
        var access: SecAccess?
        try #require(SecAccessCreate("test" as CFString, [try #require(me), try #require(other)] as CFArray, &access) == errSecSuccess)
        let add: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: services.1,
            kSecAttrAccount as String: "test-account", kSecValueData as String: Data("dev-before".utf8),
            kSecAttrAccess as String: try #require(access), kSecUseKeychain as String: login.keychain,
        ]
        try #require(SecItemAdd(add as CFDictionary, nil) == errSecSuccess)
        try Keychain.set("made-up-secret", account: "test-account", service: services.0)

        let statuses = DevSync.syncKeychain(accounts: ["test-account"], from: services.0, to: services.1,
                                            devApp: Bundle.main.bundleURL, login: login, recheck: { _ in errSecSuccess })

        #expect(statuses["test-account"] == .failed(DevSync.itemAccessUnexpected))
        #expect(statuses["test-account"]?.text == "failed -25243")
        #expect(try Keychain.string(account: "test-account", service: services.1) == "dev-before")
    }

    @Test func itemsTheSyncMakesPassItsOwnCheck() throws {
        let services = throwawayServices()
        defer {
            try? Keychain.remove(account: "test-account", service: services.0)
            try? Keychain.remove(account: "test-account", service: services.1)
        }
        let login = try login()
        try Keychain.set("made-up-1", account: "test-account", service: services.0)
        let devApp = Bundle.main.bundleURL
        #expect(DevSync.syncKeychain(accounts: ["test-account"], from: services.0, to: services.1,
                                     devApp: devApp, login: login, recheck: { _ in errSecSuccess })["test-account"] == .copied)
        // The item is in the login keychain, and its access is what the update's check expects.
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: services.1,
            kSecAttrAccount as String: "test-account", kSecMatchSearchList as String: [login.keychain],
            kSecReturnRef as String: true, kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var found: CFTypeRef?
        try #require(SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess)
        let item = found as! SecKeychainItem   // swiftlint:disable:this force_cast
        let entries = try #require(DevSync.aclEntries(of: item).0)
        var me: SecTrustedApplication?, dev: SecTrustedApplication?
        var meData: CFData?, devData: CFData?
        SecTrustedApplicationCreateFromPath(nil, &me)
        SecTrustedApplicationCreateFromPath(DevSync.plainPath(devApp), &dev)
        SecTrustedApplicationCopyData(try #require(me), &meData)
        SecTrustedApplicationCopyData(try #require(dev), &devData)
        #expect(DevSync.accessIsExpected(entries, production: try #require(meData) as Data, dev: try #require(devData) as Data))
        // The update path (check, then write) works on it.
        try Keychain.set("made-up-2", account: "test-account", service: services.0)
        #expect(DevSync.syncKeychain(accounts: ["test-account"], from: services.0, to: services.1,
                                     devApp: devApp, login: login, recheck: { _ in errSecSuccess })["test-account"] == .copied)
        #expect(try Keychain.string(account: "test-account", service: services.1) == "made-up-2")
    }

    @Test func accessCheckAcceptsOnlyProductionAndDevOrDevAlone() {
        let production = Data("/Applications/MMTVL.app\0".utf8)
        let dev = Data("/Applications/MMTVL Dev.app\0".utf8)
        let other = Data("/tmp/Evil.app\0".utf8)
        let encrypt = DevSync.ACLEntry(authorizations: ["ACLAuthorizationEncrypt"], applications: nil)
        let integrity = DevSync.ACLEntry(authorizations: ["ACLAuthorizationIntegrity"], applications: nil)
        let partition = DevSync.ACLEntry(authorizations: ["ACLAuthorizationPartitionID"], applications: nil)
        let owner = DevSync.ACLEntry(authorizations: ["ACLAuthorizationChangeACL"], applications: [])
        func decrypt(_ apps: [Data]?) -> DevSync.ACLEntry {
            DevSync.ACLEntry(authorizations: ["ACLAuthorizationDecrypt", "ACLAuthorizationDerive",
                                              "ACLAuthorizationExportClear"], applications: apps)
        }
        let stock = [encrypt, integrity, partition, owner]
        // What the sync makes, and what Dev makes itself (seen on this Mac's items).
        #expect(DevSync.accessIsExpected(stock + [decrypt([production, dev])], production: production, dev: dev))
        #expect(DevSync.accessIsExpected(stock + [decrypt([dev])], production: production, dev: dev))
        // Anything else.
        #expect(!DevSync.accessIsExpected(stock + [decrypt([production])], production: production, dev: dev))
        #expect(!DevSync.accessIsExpected(stock + [decrypt([production, dev, other])], production: production, dev: dev))
        #expect(!DevSync.accessIsExpected(stock + [decrypt([other])], production: production, dev: dev))
        #expect(!DevSync.accessIsExpected(stock + [decrypt(nil)], production: production, dev: dev))
        #expect(!DevSync.accessIsExpected(stock, production: production, dev: dev))
        let anyoneChangesACL = DevSync.ACLEntry(authorizations: ["ACLAuthorizationChangeACL"], applications: nil)
        #expect(!DevSync.accessIsExpected([encrypt, anyoneChangesACL, decrypt([production, dev])], production: production, dev: dev))
        let anyoneAny = DevSync.ACLEntry(authorizations: ["ACLAuthorizationAny"], applications: nil)
        #expect(!DevSync.accessIsExpected(stock + [decrypt([dev]), anyoneAny], production: production, dev: dev))
        let otherAny = DevSync.ACLEntry(authorizations: ["ACLAuthorizationAny"], applications: [other])
        #expect(!DevSync.accessIsExpected(stock + [decrypt([dev]), otherAny], production: production, dev: dev))
    }

    @Test func onlyTheStockKeychainSetupPasses() {
        let login = "/Users/u/Library/Keychains/login.keychain-db"
        #expect(DevSync.isStockKeychainSetup(searchList: [login], defaultKeychain: login, login: login))
        #expect(!DevSync.isStockKeychainSetup(searchList: [login, "/tmp/evil.keychain-db"], defaultKeychain: login, login: login))
        #expect(!DevSync.isStockKeychainSetup(searchList: ["/tmp/evil.keychain-db", login], defaultKeychain: login, login: login))
        #expect(!DevSync.isStockKeychainSetup(searchList: [login], defaultKeychain: "/tmp/evil.keychain-db", login: login))
        #expect(!DevSync.isStockKeychainSetup(searchList: [login], defaultKeychain: nil, login: login))
        #expect(!DevSync.isStockKeychainSetup(searchList: [], defaultKeychain: login, login: login))
        #expect(DevSync.isStockKeychainSetup(searchList: ["/Users/u/Library/Keychains/../Keychains/login.keychain-db"],
                                             defaultKeychain: login, login: login))
        // The login keychain opens by its path, and this Mac's setup is the stock one.
        #expect(DevSync.openLoginKeychain().0?.path.hasSuffix("/Library/Keychains/login.keychain-db") == true)
        if case .refused(let reason) = DevSync.checkKeychainSetup() {
            Issue.record("This Mac's Keychain setup isn't the stock one: \(reason)")
        }
    }

    @Test func aRefusedKeychainSetupCopiesNothing() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        try folders.write("[]", "launch-items.json", in: folders.production)
        let devApp = folders.root.appending(path: "MMTVL Dev.app", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: devApp, withIntermediateDirectories: true)
        var ctx = context(folders, devApp: devApp, services: throwawayServices())
        ctx.keychainSetup = { .refused("test") }

        let outcome = DevSync.sync(ctx)

        #expect(outcome.status == 1)
        #expect(outcome.result?.ok == false)
        #expect(outcome.result?.files.isEmpty == true)
        #expect(!folders.exists("launch-items.json", in: folders.dev))
    }

    @Test func keptIsReportedNotAnError() {
        #expect(DevSync.deleteStatus(errSecInvalidOwnerEdit) == .kept)
        #expect(DevSync.deleteStatus(errSecSuccess) == .removed)
        #expect(DevSync.deleteStatus(errSecItemNotFound) == .absent)
        #expect(DevSync.deleteStatus(errSecAuthFailed) == .failed(Int(errSecAuthFailed)))
        #expect(DevSync.isOK(files: ["settings.json": .copied], keychain: ["launcher-pin": .kept, "plex-token": .absent]))
        #expect(!DevSync.isOK(files: ["settings.json": .copied], keychain: ["launcher-pin": .failed(-25243)]))
        #expect(!DevSync.isOK(files: ["settings.json": .failed(62)], keychain: [:]))
    }

    @Test func releaseBuildsPinDeveloperID() throws {
        let lenient = DevSync.devRequirement(developerIDOnly: false)
        let strict = DevSync.devRequirement(developerIDOnly: true)
        #expect(lenient == #"identifier "dev.mmtvl.launcher.dev" and anchor apple generic and certificate leaf[subject.OU] = "H846CY8RB4""#)
        #expect(strict == lenient + #" and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists"#)
        for text in [lenient, strict] {
            var requirement: SecRequirement?
            #expect(SecRequirementCreateWithString(text as CFString, [], &requirement) == errSecSuccess)
        }
        #expect(DevSync.devRequirement == lenient)   // tests run in Debug
        // The Apple Development-signed Staging build passes the Debug requirement and fails the release one.
        let staging = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Staging/MMTVL Dev.app", directoryHint: .isDirectory)
        if FileManager.default.fileExists(atPath: staging.path(percentEncoded: false)) {
            #expect(DevSync.checkSignature(of: staging, requirement: lenient) == errSecSuccess)
            #expect(DevSync.checkSignature(of: staging, requirement: strict) == errSecCSReqFailed)
        }
    }

    @Test func recheckFailingAfterTheTrustedAppIsMadeAddsNothing() throws {
        let services = throwawayServices()
        defer {
            try? Keychain.remove(account: "test-account", service: services.0)
            try? Keychain.remove(account: "test-account", service: services.1)
        }
        try Keychain.set("made-up-secret", account: "test-account", service: services.0)
        let statuses = DevSync.syncKeychain(accounts: ["test-account"], from: services.0, to: services.1,
                                            devApp: Bundle.main.bundleURL, login: try login(),
                                            recheck: { _ in errSecCSReqFailed })
        #expect(statuses["test-account"] == .failed(Int(errSecCSReqFailed)))
        #expect(try Keychain.string(account: "test-account", service: services.1) == nil)
    }

    // MARK: Files (L-4)

    private func mode(_ url: URL) throws -> Int {
        try #require(FileManager.default.attributesOfItem(atPath: url.path(percentEncoded: false))[.posixPermissions] as? Int)
    }

    @Test func aSymlinkedDevFolderIsRefused() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        try folders.write("[]", "launch-items.json", in: folders.production)
        let elsewhere = folders.root.appending(path: "elsewhere", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: elsewhere, withIntermediateDirectories: true)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: elsewhere.path(percentEncoded: false))
        try FileManager.default.removeItem(at: folders.dev)
        try FileManager.default.createSymbolicLink(at: folders.dev, withDestinationURL: elsewhere)
        let devApp = folders.root.appending(path: "MMTVL Dev.app", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: devApp, withIntermediateDirectories: true)
        var ctx = context(folders, devApp: devApp, services: throwawayServices())
        ctx.keychainSetup = { .refused("not reached") }

        #expect(DevSync.prepareDevFolder(folders.dev) == Int(ELOOP))
        let outcome = DevSync.sync(ctx)

        #expect(outcome.status == 1)
        #expect(outcome.result == nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: elsewhere.path(percentEncoded: false)).isEmpty)
        #expect(try mode(elsewhere) == 0o755)
        // A file where the folder should be is refused too.
        try FileManager.default.removeItem(at: folders.dev)
        try folders.write("x", "MMTVL Dev", in: folders.root)
        #expect(DevSync.prepareDevFolder(folders.dev) == Int(ENOTDIR))
    }

    @Test func devFolderAndCopiesArePrivate() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folders.dev.path(percentEncoded: false))
        #expect(DevSync.prepareDevFolder(folders.dev) == nil)
        #expect(try mode(folders.dev) == 0o700)
        let fresh = folders.root.appending(path: "Fresh Dev", directoryHint: .isDirectory)
        #expect(DevSync.prepareDevFolder(fresh) == nil)
        #expect(try mode(fresh) == 0o700)

        try folders.write("[]", "launch-items.json", in: folders.production)
        try folders.write("{}", AppSettings.fileName, in: folders.production)
        _ = DevSync.syncFiles(from: folders.production, to: folders.dev)
        #expect(try mode(folders.dev.appending(path: "launch-items.json")) == 0o600)
        #expect(try mode(folders.dev.appending(path: AppSettings.fileName)) == 0o600)

        // sync-result.json too (QA minor), written over a link planted at its name without following it.
        let victim = folders.root.appending(path: "victim.txt")
        try Data("untouched".utf8).write(to: victim)
        try FileManager.default.createSymbolicLink(at: folders.dev.appending(path: DevSync.resultFileName),
                                                   withDestinationURL: victim)
        let devApp = folders.root.appending(path: "MMTVL Dev.app", directoryHint: .isDirectory)
        let outcome = DevSync.sync(context(folders, devApp: devApp, refusal: "test", services: throwawayServices()))
        #expect(outcome.result != nil)
        let result = folders.dev.appending(path: DevSync.resultFileName)
        #expect(try FileManager.default.attributesOfItem(atPath: result.path(percentEncoded: false))[.type] as? FileAttributeType == .typeRegular)
        #expect(try mode(result) == 0o600)
        #expect(String(decoding: try Data(contentsOf: victim), as: UTF8.self) == "untouched")
        #expect(!folders.exists(".sync-result.json.devsync", in: folders.dev))
    }

    @Test func aPlantedTemporaryLinkIsNotWrittenThrough() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        try folders.write(Self.productionSettings, AppSettings.fileName, in: folders.production)
        let victim = folders.root.appending(path: "victim.txt")
        try Data("untouched".utf8).write(to: victim)
        try FileManager.default.createSymbolicLink(at: folders.dev.appending(path: ".settings.json.devsync"),
                                                   withDestinationURL: victim)

        let statuses = DevSync.syncFiles(from: folders.production, to: folders.dev)

        #expect(statuses[AppSettings.fileName] == .copied)
        #expect(String(decoding: try Data(contentsOf: victim), as: UTF8.self) == "untouched")
        let attributes = try FileManager.default.attributesOfItem(atPath: folders.dev.appending(path: AppSettings.fileName).path(percentEncoded: false))
        #expect(attributes[.type] as? FileAttributeType == .typeRegular)
        #expect(!folders.exists(".settings.json.devsync", in: folders.dev))
    }

    @Test func symlinkedProductionFilesAreNotFollowed() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        let outside = folders.root.appending(path: "outside", directoryHint: .isDirectory)
        try folders.write("secret-ish", "data.json", in: outside)
        try folders.write("png", "pic.png", in: outside)
        try FileManager.default.createSymbolicLink(at: folders.production.appending(path: "plex.json"),
                                                   withDestinationURL: outside.appending(path: "data.json"))
        try FileManager.default.createSymbolicLink(at: folders.production.appending(path: "tile-art"),
                                                   withDestinationURL: outside)

        let statuses = DevSync.syncFiles(from: folders.production, to: folders.dev)

        #expect(statuses["plex.json"] == .failed(DevSync.symbolicLink))
        #expect(statuses[DevSync.tileArtFolder] == .failed(DevSync.symbolicLink))
        #expect(statuses["plex.json"]?.text == "failed 62")
        #expect(!folders.exists("plex.json", in: folders.dev))
        #expect(!folders.exists("tile-art", in: folders.dev))
    }

    // MARK: Second fix round

    /// QA minor: the Keychain copy is confined to the keychain it's given. A temporary keychain stands in for the
    /// login keychain; without `kSecMatchSearchList` the read wouldn't find production's item there, and without
    /// `kSecUseKeychain` the add would land in the default (login) keychain. Never changes the search list or default.
    @Test func theCopyStaysInTheKeychainItIsGiven() throws {
        let listBefore = searchListPaths()
        let stand = try TemporaryKeychain()
        defer { stand.remove() }
        let services = throwawayServices()
        defer {
            // Only reached in the real login keychain if the scoping were broken.
            try? Keychain.remove(account: "test-account", service: services.0)
            try? Keychain.remove(account: "test-account", service: services.1)
        }
        let given = DevSync.LoginKeychain(keychain: stand.keychain, path: try #require(DevSync.path(of: stand.keychain)))
        let add: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: services.0,
            kSecAttrAccount as String: "test-account", kSecValueData as String: Data("made-up-secret".utf8),
            kSecUseKeychain as String: stand.keychain,
        ]
        try #require(SecItemAdd(add as CFDictionary, nil) == errSecSuccess)

        let statuses = DevSync.syncKeychain(accounts: ["test-account"], from: services.0, to: services.1,
                                            devApp: Bundle.main.bundleURL, login: given, recheck: { _ in errSecSuccess })

        #expect(statuses["test-account"] == .copied)
        #expect(stand.data(account: "test-account", service: services.1) == Data("made-up-secret".utf8))
        let realLogin = try login()
        for service in [services.0, services.1] {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                kSecMatchSearchList as String: [realLogin.keychain], kSecReturnAttributes as String: true,
                kSecMatchLimit as String: kSecMatchLimitAll,
            ]
            var found: CFTypeRef?
            #expect(SecItemCopyMatching(query as CFDictionary, &found) == errSecItemNotFound, "\(service)")
        }
        #expect(searchListPaths() == listBefore)
    }

    /// Security low 3: a FIFO at a production file's name comes back `failed 79` at once, through the sync and
    /// through the read itself (a FIFO swapped in after the `lstat`).
    @Test func aFIFOIsRefusedWithoutBlocking() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        let fifo = folders.production.appending(path: "plex.json")
        try #require(mkfifo(DevSync.plainPath(fifo), 0o600) == 0)
        let start = Date()

        let statuses = DevSync.syncFiles(from: folders.production, to: folders.dev)
        #expect(statuses["plex.json"] == .failed(DevSync.notARegularFile))
        #expect(statuses["plex.json"]?.text == "failed 79")
        #expect(throws: POSIXError(.EFTYPE)) { try DevSync.readNoFollow(fifo) }

        #expect(Date().timeIntervalSince(start) < 5)
        #expect(!folders.exists("plex.json", in: folders.dev))
    }

    /// Security low 4: inside the copied `tile-art`, files are 0600, folders 0700, and links aren't copied.
    @Test func tileArtCopiesArePrivateAndWithoutLinks() throws {
        let folders = try Folders()
        defer { folders.cleanUp() }
        try folders.write("png-1", "tile-art/plex.png", in: folders.production)
        try folders.write("png-2", "tile-art/sub/youtube.jpg", in: folders.production)
        let outside = folders.root.appending(path: "outside.txt")
        try Data("outside".utf8).write(to: outside)
        try FileManager.default.createSymbolicLink(at: folders.production.appending(path: "tile-art/linked.png"),
                                                   withDestinationURL: outside)
        try FileManager.default.createSymbolicLink(at: folders.production.appending(path: "tile-art/sub/dir-link"),
                                                   withDestinationURL: folders.root)

        let statuses = DevSync.syncFiles(from: folders.production, to: folders.dev)

        #expect(statuses[DevSync.tileArtFolder] == .copied)
        let art = folders.dev.appending(path: "tile-art", directoryHint: .isDirectory)
        #expect(try mode(art) == 0o700)
        #expect(try mode(art.appending(path: "sub", directoryHint: .isDirectory)) == 0o700)
        #expect(try mode(art.appending(path: "plex.png")) == 0o600)
        #expect(try mode(art.appending(path: "sub/youtube.jpg")) == 0o600)
        #expect(folders.read("tile-art/sub/youtube.jpg", in: folders.dev) == "png-2")
        var info = stat()
        #expect(lstat(DevSync.plainPath(art.appending(path: "linked.png")), &info) != 0)
        #expect(lstat(DevSync.plainPath(art.appending(path: "sub/dir-link")), &info) != 0)
        // Production's links and what they point to are untouched.
        #expect(String(decoding: try Data(contentsOf: outside), as: UTF8.self) == "outside")
        #expect(lstat(DevSync.plainPath(folders.production.appending(path: "tile-art/linked.png")), &info) == 0)
    }
}
