import Foundation

class FolderBookmarkService {
    static let shared = FolderBookmarkService()

    private let bookmarkKey = "faba_folder_bookmark"

    private init() {}

    /// Save a security-scoped bookmark for the FABA folder
    func saveFabaFolder(_ url: URL) -> Bool {
        do {
            let bookmarkData = try url.bookmarkData(
                options: .minimalBookmark,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            UserDefaults.standard.set(bookmarkData, forKey: bookmarkKey)
            return true
        } catch {
            print("Failed to save bookmark: \(error)")
            return false
        }
    }

    /// Restore the saved FABA folder URL
    func restoreFabaFolder() -> URL? {
        guard let bookmarkData = UserDefaults.standard.data(forKey: bookmarkKey) else {
            return nil
        }

        do {
            var isStale = false
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )

            if isStale {
                // Try to refresh the bookmark
                _ = saveFabaFolder(url)
            }

            return url
        } catch {
            print("Failed to restore bookmark: \(error)")
            return nil
        }
    }

    /// Check if we have a saved FABA folder
    var hasSavedFolder: Bool {
        UserDefaults.standard.data(forKey: bookmarkKey) != nil
    }

    /// Clear the saved folder
    func clearSavedFolder() {
        UserDefaults.standard.removeObject(forKey: bookmarkKey)
    }

    /// Get the MKI01 folder inside the FABA root, creating it if needed
    func getMKI01Folder(from fabaRoot: URL) -> URL? {
        guard fabaRoot.startAccessingSecurityScopedResource() else {
            return nil
        }
        defer { fabaRoot.stopAccessingSecurityScopedResource() }

        let mki01 = fabaRoot.appendingPathComponent("MKI01")

        // Check if MKI01 exists
        if FileManager.default.fileExists(atPath: mki01.path) {
            return mki01
        }

        // Try to create it
        do {
            try FileManager.default.createDirectory(at: mki01, withIntermediateDirectories: true)
            return mki01
        } catch {
            print("Failed to create MKI01: \(error)")
            return nil
        }
    }
}
