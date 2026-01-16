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

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Text("Account")
                        Spacer()
                        Text(authService.userEmail ?? "")
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button("Esci", role: .destructive) {
                        authService.logout()
                    }
                }
            }
            .navigationTitle("Impostazioni")
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthService())
}
