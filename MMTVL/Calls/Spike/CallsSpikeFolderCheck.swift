#if DEBUG
import Darwin
import Foundation

/// M16 spike (throwaway, Debug only; deleted in step 7), security review M1: the command and dump folders and the
/// command files must belong to the user running MMTVL, and the folders must be closed to group and others, so no
/// other account can drive MMTVL's Accessibility grant (or read dumps) through them.
nonisolated enum CallsSpikeFolderCheck {
    /// The folder (symlinks resolved), or nil unless it is an absolute existing directory owned by this user with
    /// no group or other permission bits (`mode & 0o077 == 0`).
    static func privateFolder(_ path: String?) -> URL? {
        guard let path, path.hasPrefix("/") else { return nil }
        let folder = URL(filePath: path, directoryHint: .isDirectory).resolvingSymlinksInPath()
        var info = stat()
        guard lstat(folder.path(percentEncoded: false), &info) == 0, (info.st_mode & S_IFMT) == S_IFDIR,
              isOwnedByMe(info), (info.st_mode & 0o077) == 0 else { return nil }
        return folder
    }

    /// A file's (or folder's) owner is the user running MMTVL.
    static func isOwnedByMe(_ info: stat) -> Bool {
        info.st_uid == getuid()
    }
}
#endif
