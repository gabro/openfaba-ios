import Foundation
import UniformTypeIdentifiers

enum SyncStep {
    case idle
    case preparingFolder
    case downloading(current: Int, total: Int, filename: String)
    case writing(current: Int, total: Int, filename: String)
    case completed(successful: Int, failed: Int)
    case error(String)
}

@MainActor
class SyncService: ObservableObject {
    @Published var currentStep: SyncStep = .idle
    @Published var progress: Double = 0

    private let apiService: FabaAPIService

    init(apiService: FabaAPIService) {
        self.apiService = apiService
    }

    func syncCharacter(
        _ character: FabaCharacter,
        tracks: [Track],
        to mki01URL: URL,
        rootURL: URL
    ) async {
        let validTracks = tracks.filter { $0.audioUrl != nil }
        let total = validTracks.count

        guard total > 0 else {
            currentStep = .error("Nessuna traccia da sincronizzare")
            return
        }

        // Prepare folder
        currentStep = .preparingFolder
        progress = 0

        let characterFolder = mki01URL.appendingPathComponent(character.normalizedDir)

        do {
            // Ensure we have access to the root folder
            guard rootURL.startAccessingSecurityScopedResource() else {
                currentStep = .error("Impossibile accedere alla cartella FABA")
                return
            }
            defer { rootURL.stopAccessingSecurityScopedResource() }

            // Create character folder if needed
            if !FileManager.default.fileExists(atPath: characterFolder.path) {
                try FileManager.default.createDirectory(at: characterFolder, withIntermediateDirectories: true)
            }

            // Clear existing MKI files
            let existingFiles = try FileManager.default.contentsOfDirectory(at: characterFolder, includingPropertiesForKeys: nil)
            for file in existingFiles where file.pathExtension.uppercased() == "MKI" {
                try FileManager.default.removeItem(at: file)
            }

        } catch {
            currentStep = .error("Errore preparazione cartella: \(error.localizedDescription)")
            return
        }

        // Download and write each track
        var successful = 0
        var failed = 0

        for (index, track) in validTracks.enumerated() {
            guard let audioURLString = track.audioUrl,
                  let audioURL = URL(string: audioURLString) else {
                failed += 1
                continue
            }

            let filename = track.filename
            let fileURL = characterFolder.appendingPathComponent(filename)
            let currentNum = index + 1

            // Download
            currentStep = .downloading(current: currentNum, total: total, filename: filename)
            progress = Double(index) / Double(total)

            do {
                let (tempURL, _) = try await URLSession.shared.download(from: audioURL)

                // Write
                currentStep = .writing(current: currentNum, total: total, filename: filename)

                // Access the security scoped resource for writing
                guard rootURL.startAccessingSecurityScopedResource() else {
                    failed += 1
                    continue
                }

                // Move downloaded file to destination
                if FileManager.default.fileExists(atPath: fileURL.path) {
                    try FileManager.default.removeItem(at: fileURL)
                }
                try FileManager.default.moveItem(at: tempURL, to: fileURL)

                rootURL.stopAccessingSecurityScopedResource()

                successful += 1
                progress = Double(currentNum) / Double(total)

            } catch {
                print("Error downloading \(filename): \(error)")
                failed += 1
            }
        }

        // Complete
        progress = 1.0
        currentStep = .completed(successful: successful, failed: failed)
    }

    func reset() {
        currentStep = .idle
        progress = 0
    }
}
