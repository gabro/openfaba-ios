import SwiftUI
import UniformTypeIdentifiers

struct ContentListView: View {
    @EnvironmentObject var authService: AuthService
    @State private var syncService: SyncService?
    @State private var characters: [FabaCharacter] = []
    @State private var audioGroups: [AudioGroup] = []
    @State private var isLoading = true
    @State private var error: String?
    @State private var selectedCharacter: FabaCharacter?
    @State private var showFolderPicker = false
    @State private var showSyncProgress = false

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
                            selectedCharacter = character
                            showFolderPicker = true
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
            .fileImporter(
                isPresented: $showFolderPicker,
                allowedContentTypes: [.folder],
                allowsMultipleSelection: false
            ) { result in
                handleFolderSelection(result)
            }
            .sheet(isPresented: $showSyncProgress) {
                if let syncService = syncService {
                    SyncProgressView(syncService: syncService) {
                        showSyncProgress = false
                        syncService.reset()
                    }
                }
            }
        }
    }

    private func loadContent() async {
        isLoading = true
        error = nil

        let apiService = FabaAPIService(authService: authService)

        // Initialize sync service if needed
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

    private func handleFolderSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let folderURL = urls.first,
                  let character = selectedCharacter else { return }

            // Get tracks for this character
            guard let audioGroup = audioGroups.first(where: { $0.characterDir == character.normalizedDir }),
                  let tracks = audioGroup.chapters else {
                error = "Nessuna traccia trovata per questo contenuto"
                return
            }

            showSyncProgress = true

            Task {
                await syncService?.syncCharacter(character, tracks: tracks, to: folderURL)
            }

        case .failure(let error):
            self.error = error.localizedDescription
        }

        selectedCharacter = nil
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
