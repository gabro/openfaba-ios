import SwiftUI
import UniformTypeIdentifiers

struct ContentListView: View {
    @EnvironmentObject var authService: AuthService
    @State private var syncService: SyncService?
    @State private var characters: [FabaCharacter] = []
    @State private var audioGroups: [AudioGroup] = []
    @State private var isLoading = true
    @State private var error: String?
    @State private var showFolderPicker = false
    @State private var showSyncProgress = false
    @State private var pendingSync: (FabaCharacter, [Track])? = nil

    private let bookmarkService = FolderBookmarkService.shared

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Caricamento...")
                } else if let error = error {
                    ContentUnavailableView {
                        Label("Errore", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(error)
                    } actions: {
                        Button("Riprova") {
                            Task { await loadContent() }
                        }
                    }
                } else if characters.isEmpty {
                    ContentUnavailableView {
                        Label("Nessun contenuto", systemImage: "tray")
                    } description: {
                        Text("Non hai ancora contenuti nel tuo account")
                    }
                } else {
                    List(characters) { character in
                        CharacterRow(
                            character: character,
                            trackCount: trackCount(for: character)
                        ) {
                            startSync(for: character)
                        }
                    }
                }
            }
            .navigationTitle("I tuoi contenuti")
            .refreshable {
                await loadContent()
            }
            .task {
                await loadContent()
            }
            .sheet(isPresented: $showFolderPicker) {
                FolderPicker { url in
                    handleFolderSelection(url)
                    showFolderPicker = false
                } onCancel: {
                    showFolderPicker = false
                    pendingSync = nil
                }
            }
            .sheet(isPresented: $showSyncProgress) {
                if let syncService = syncService {
                    SyncProgressView(syncService: syncService) {
                        showSyncProgress = false
                        syncService.reset()
                    }
                }
            }
            .alert("Seleziona cartella FABA", isPresented: .init(
                get: { pendingSync != nil && !bookmarkService.hasSavedFolder && !showFolderPicker },
                set: { if !$0 { pendingSync = nil } }
            )) {
                Button("Seleziona") {
                    showFolderPicker = true
                }
                Button("Annulla", role: .cancel) {
                    pendingSync = nil
                }
            } message: {
                Text("Collega il FABA via USB e seleziona la sua cartella principale (es. FABA-BOX). Lo dovrai fare solo una volta.")
            }
        }
    }

    private func loadContent() async {
        isLoading = true
        error = nil

        let apiService = FabaAPIService(authService: authService)

        if syncService == nil {
            syncService = SyncService(apiService: apiService)
        }

        do {
            async let charactersTask = apiService.fetchCharacters()
            async let audioTask = apiService.fetchAudio()

            characters = try await charactersTask
            audioGroups = try await audioTask
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }

    private func trackCount(for character: FabaCharacter) -> Int {
        audioGroups
            .first { $0.characterDir == character.normalizedDir }?
            .chapters?.count ?? 0
    }

    private func startSync(for character: FabaCharacter) {
        // Get tracks for this character
        guard let audioGroup = audioGroups.first(where: { $0.characterDir == character.normalizedDir }),
              let tracks = audioGroup.chapters else {
            error = "Nessuna traccia trovata per questo contenuto"
            return
        }

        // Check if we have a saved FABA folder
        if let fabaRoot = bookmarkService.restoreFabaFolder() {
            // We have a saved folder, use it directly
            performSync(character: character, tracks: tracks, fabaRoot: fabaRoot)
        } else {
            // Need to ask user to select folder
            pendingSync = (character, tracks)
        }
    }

    private func handleFolderSelection(_ folderURL: URL) {
        // Save the folder for future use
        _ = bookmarkService.saveFabaFolder(folderURL)

        // If we have a pending sync, execute it
        if let (character, tracks) = pendingSync {
            performSync(character: character, tracks: tracks, fabaRoot: folderURL)
        }

        pendingSync = nil
    }

    private func performSync(character: FabaCharacter, tracks: [Track], fabaRoot: URL) {
        // Get or create MKI01 folder
        guard fabaRoot.startAccessingSecurityScopedResource() else {
            error = "Impossibile accedere alla cartella FABA"
            return
        }

        let mki01 = fabaRoot.appendingPathComponent("MKI01")

        // Create MKI01 if it doesn't exist
        if !FileManager.default.fileExists(atPath: mki01.path) {
            do {
                try FileManager.default.createDirectory(at: mki01, withIntermediateDirectories: true)
            } catch {
                fabaRoot.stopAccessingSecurityScopedResource()
                self.error = "Impossibile creare la cartella MKI01"
                return
            }
        }

        fabaRoot.stopAccessingSecurityScopedResource()

        showSyncProgress = true

        Task {
            await syncService?.syncCharacter(character, tracks: tracks, to: mki01, rootURL: fabaRoot)
        }
    }
}

struct CharacterRow: View {
    let character: FabaCharacter
    let trackCount: Int
    let onSync: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            // Image
            AsyncImage(url: character.displayImage) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                RoundedRectangle(cornerRadius: 8)
                    .fill(.gray.opacity(0.2))
            }
            .frame(width: 60, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(character.title)
                    .font(.headline)

                HStack {
                    Text(character.normalizedDir)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if trackCount > 0 {
                        Text("·")
                            .foregroundStyle(.secondary)
                        Text("\(trackCount) tracce")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            // Sync button
            Button {
                onSync()
            } label: {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.purple)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ContentListView()
        .environmentObject(AuthService())
}
