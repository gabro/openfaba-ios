import SwiftUI
import AVFoundation

struct QRScannerView: View {
    @EnvironmentObject var authService: AuthService
    @State private var scannedCode: String?
    @State private var manualCode = ""
    @State private var showManualEntry = false
    @State private var isRegistering = false
    @State private var result: RegistrationResult?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if showManualEntry {
                    manualEntryView
                } else {
                    scannerView
                }

                // Result message
                if let result = result {
                    resultView(result)
                }
            }
            .navigationTitle("Aggiungi contenuto")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(showManualEntry ? "Scansiona" : "Inserisci codice") {
                        showManualEntry.toggle()
                        self.result = nil
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var scannerView: some View {
        VStack(spacing: 16) {
            Text("Inquadra il QR code sulla figurina")
                .foregroundStyle(.secondary)

            QRCodeScanner { code in
                scannedCode = code
                Task {
                    await registerCode(code)
                }
            }
            .frame(height: 300)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(.purple.opacity(0.5), lineWidth: 2)
            )
            .padding()

            Text("oppure")
                .foregroundStyle(.secondary)

            Button("Inserisci il codice manualmente") {
                showManualEntry = true
            }
            .foregroundStyle(.purple)
        }
    }

    @ViewBuilder
    private var manualEntryView: some View {
        VStack(spacing: 20) {
            Text("Inserisci il codice che trovi vicino al QR code")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            TextField("Es: ABC123XYZ", text: $manualCode)
                .textFieldStyle(.roundedBorder)
                .textCase(.uppercase)
                .autocapitalization(.allCharacters)
                .padding(.horizontal)

            Button {
                Task {
                    await registerCode(manualCode.uppercased())
                }
            } label: {
                if isRegistering {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text("Registra")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(manualCode.isEmpty || isRegistering)
            .padding(.horizontal)

            Spacer()
        }
        .padding(.top, 40)
    }

    @ViewBuilder
    private func resultView(_ result: RegistrationResult) -> some View {
        HStack {
            Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(result.success ? .green : .red)

            Text(result.message)
                .foregroundStyle(result.success ? .green : .red)
        }
        .padding()
        .background(result.success ? Color.green.opacity(0.1) : Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .padding(.horizontal)
    }

    private func registerCode(_ code: String) async {
        isRegistering = true
        result = nil

        let apiService = FabaAPIService(authService: authService)

        do {
            let response = try await apiService.registerCode(code)
            if response.result {
                result = RegistrationResult(success: true, message: "Contenuto registrato con successo!")
                manualCode = ""
            } else {
                result = RegistrationResult(success: false, message: response.message)
            }
        } catch {
            result = RegistrationResult(success: false, message: error.localizedDescription)
        }

        isRegistering = false
    }
}

struct RegistrationResult {
    let success: Bool
    let message: String
}

// Simple QR Code Scanner using AVFoundation
struct QRCodeScanner: UIViewControllerRepresentable {
    let onCodeScanned: (String) -> Void

    func makeUIViewController(context: Context) -> QRScannerViewController {
        let controller = QRScannerViewController()
        controller.onCodeScanned = onCodeScanned
        return controller
    }

    func updateUIViewController(_ uiViewController: QRScannerViewController, context: Context) {}
}

class QRScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCodeScanned: ((String) -> Void)?
    private var captureSession: AVCaptureSession?
    private var previewLayer: AVCaptureVideoPreviewLayer?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupCamera()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    private func setupCamera() {
        let session = AVCaptureSession()

        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device) else {
            return
        }

        if session.canAddInput(input) {
            session.addInput(input)
        }

        let output = AVCaptureMetadataOutput()
        if session.canAddOutput(output) {
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: .main)
            output.metadataObjectTypes = [.qr]
        }

        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.frame = view.bounds
        view.layer.addSublayer(preview)

        self.captureSession = session
        self.previewLayer = preview

        DispatchQueue.global(qos: .background).async {
            session.startRunning()
        }
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        if let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
           let code = object.stringValue {
            captureSession?.stopRunning()
            onCodeScanned?(code)
        }
    }
}

#Preview {
    QRScannerView()
        .environmentObject(AuthService())
}
