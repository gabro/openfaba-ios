import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authService: AuthService

    var body: some View {
        Group {
            if authService.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            ContentListView()
                .tabItem {
                    Label("Contenuti", systemImage: "square.grid.2x2")
                }

            QRScannerView()
                .tabItem {
                    Label("Aggiungi", systemImage: "qrcode.viewfinder")
                }

            SettingsView()
                .tabItem {
                    Label("Impostazioni", systemImage: "gear")
                }
        }
        .tint(.purple)
    }
}

struct SettingsView: View {
    @EnvironmentObject var authService: AuthService
    @State private var showFolderPicker = false
    @State private var fabaFolderName: String? = nil

    private let bookmarkService = FolderBookmarkService.shared

    var body: some View {
        NavigationStack {
            List {
                Section("Account") {
                    HStack {
                        Text("Email")
                        Spacer()
                        Text(authService.userEmail ?? "")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Dispositivo FABA") {
                    HStack {
                        Text("Cartella")
                        Spacer()
                        if let name = fabaFolderName {
                            Text(name)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("Non configurata")
                                .foregroundStyle(.secondary)
                        }
                    }

                    Button("Cambia cartella FABA") {
                        showFolderPicker = true
                    }

                    if bookmarkService.hasSavedFolder {
                        Button("Rimuovi configurazione", role: .destructive) {
                            bookmarkService.clearSavedFolder()
                            fabaFolderName = nil
                        }
                    }
                }

                Section {
                    Button("Esci", role: .destructive) {
                        authService.logout()
                    }
                }
            }
            .navigationTitle("Impostazioni")
            .onAppear {
                updateFolderName()
            }
            .sheet(isPresented: $showFolderPicker) {
                FolderPicker { url in
                    _ = bookmarkService.saveFabaFolder(url)
                    updateFolderName()
                    showFolderPicker = false
                } onCancel: {
                    showFolderPicker = false
                }
            }
        }
    }

    private func updateFolderName() {
        if let url = bookmarkService.restoreFabaFolder() {
            fabaFolderName = url.lastPathComponent
        } else {
            fabaFolderName = nil
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthService())
}
