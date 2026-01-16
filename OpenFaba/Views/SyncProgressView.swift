import SwiftUI

struct SyncProgressView: View {
    @ObservedObject var syncService: SyncService
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            // Status icon
            statusIcon
                .font(.system(size: 60))
                .foregroundStyle(statusColor)

            // Title
            Text(statusTitle)
                .font(.title2.bold())

            // Detail
            Text(statusDetail)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            // Progress bar
            if showProgressBar {
                VStack(spacing: 8) {
                    ProgressView(value: syncService.progress)
                        .tint(.purple)

                    Text("\(Int(syncService.progress * 100))%")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 40)
            }

            Spacer()

            // Dismiss button
            if canDismiss {
                Button("Chiudi") {
                    onDismiss()
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
            }
        }
        .padding()
        .presentationDetents([.medium])
        .interactiveDismissDisabled(!canDismiss)
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch syncService.currentStep {
        case .idle, .preparingFolder:
            ProgressView()
                .scaleEffect(1.5)
        case .downloading:
            Image(systemName: "arrow.down.circle")
        case .writing:
            Image(systemName: "externaldrive.badge.checkmark")
        case .completed(_, let failed):
            if failed == 0 {
                Image(systemName: "checkmark.circle.fill")
            } else {
                Image(systemName: "exclamationmark.triangle.fill")
            }
        case .error:
            Image(systemName: "xmark.circle.fill")
        }
    }

    private var statusColor: Color {
        switch syncService.currentStep {
        case .completed(_, let failed) where failed == 0:
            return .green
        case .completed:
            return .orange
        case .error:
            return .red
        default:
            return .purple
        }
    }

    private var statusTitle: String {
        switch syncService.currentStep {
        case .idle:
            return "Preparazione..."
        case .preparingFolder:
            return "Preparazione cartella"
        case .downloading(let current, let total, _):
            return "Download \(current)/\(total)"
        case .writing(let current, let total, _):
            return "Scrittura \(current)/\(total)"
        case .completed(_, let failed):
            if failed == 0 {
                return "Completato!"
            } else {
                return "Completato con errori"
            }
        case .error:
            return "Errore"
        }
    }

    private var statusDetail: String {
        switch syncService.currentStep {
        case .idle:
            return "Attendere prego..."
        case .preparingFolder:
            return "Preparazione della cartella sul dispositivo"
        case .downloading(_, _, let filename):
            return "Download dal server: \(filename)"
        case .writing(_, _, let filename):
            return "Scrittura su FABA: \(filename)"
        case .completed(let successful, let failed):
            if failed == 0 {
                return "\(successful) tracce sincronizzate con successo"
            } else {
                return "\(successful) OK, \(failed) fallite"
            }
        case .error(let message):
            return message
        }
    }

    private var showProgressBar: Bool {
        switch syncService.currentStep {
        case .downloading, .writing:
            return true
        default:
            return false
        }
    }

    private var canDismiss: Bool {
        switch syncService.currentStep {
        case .completed, .error:
            return true
        default:
            return false
        }
    }
}

#Preview {
    SyncProgressView(syncService: SyncService(apiService: FabaAPIService(authService: AuthService()))) {
        print("Dismissed")
    }
}
