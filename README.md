# OpenFaba iOS

App iOS nativa per sincronizzare contenuti FABA direttamente dall'iPhone.

## Requisiti

- iPhone con USB-C (iPhone 15 o successivi)
- iOS 17+
- Xcode 15+
- Un account myFaba con contenuti acquistati

## Setup Progetto

1. Apri Xcode
2. Crea un nuovo progetto iOS App:
   - Product Name: `OpenFaba`
   - Interface: `SwiftUI`
   - Language: `Swift`
   - Deseleziona "Include Tests"

3. Copia i file dalla cartella `OpenFaba/` nel progetto Xcode:
   - `App/OpenFabaApp.swift` → sostituisci il file generato
   - `Views/*.swift` → aggiungi al progetto
   - `Services/*.swift` → aggiungi al progetto
   - `Models/*.swift` → aggiungi al progetto

4. Aggiungi le chiavi al `Info.plist`:
   - `NSCameraUsageDescription`: Permesso fotocamera per QR
   - `UIFileSharingEnabled`: YES
   - `LSSupportsOpeningDocumentsInPlace`: YES
   - `UISupportsDocumentBrowser`: YES

5. In Signing & Capabilities:
   - Seleziona il tuo Team
   - Aggiungi capability: "Supports opening documents in place"

## Utilizzo

1. Collega il FABA all'iPhone via cavo USB-C
2. Apri l'app e fai login con le tue credenziali myFaba
3. Vedrai la lista dei tuoi contenuti
4. Tocca il pulsante di download su un contenuto
5. Seleziona la cartella `MKI01` del FABA nell'app Files
6. Attendi il completamento della sincronizzazione

## Struttura

```
OpenFaba/
├── App/
│   └── OpenFabaApp.swift      # Entry point
├── Views/
│   ├── ContentView.swift      # Main view router
│   ├── LoginView.swift        # Login screen
│   ├── ContentListView.swift  # Content list
│   ├── SyncProgressView.swift # Sync progress modal
│   └── QRScannerView.swift    # QR code scanner
├── Services/
│   ├── AuthService.swift      # AWS Cognito auth
│   ├── FabaAPIService.swift   # API calls
│   └── SyncService.swift      # Download & sync
└── Models/
    ├── Character.swift        # Content model
    └── Track.swift            # Audio track model
```

## Note

- L'app richiede un iPhone fisico per testare (il simulatore non supporta USB)
- Il FABA deve essere montato e visibile nell'app Files prima di sincronizzare
- I file vengono scaricati dal server myFaba e scritti direttamente sul dispositivo
