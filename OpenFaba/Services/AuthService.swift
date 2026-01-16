import Foundation
import CryptoKit

// Cognito configuration
private let userPoolId = "eu-west-3_55n00IVB6"
private let clientId = "578g34gv9hski7agkj66ecrcup"
private let region = "eu-west-3"

struct AuthTokens: Codable {
    let idToken: String
    let accessToken: String
    let refreshToken: String
}

struct StoredCredentials: Codable {
    let email: String
    let tokens: AuthTokens
}

@MainActor
class AuthService: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var error: String?
    @Published var userEmail: String?

    private(set) var tokens: AuthTokens?

    private let credentialsKey = "faba_credentials"

    init() {
        loadStoredCredentials()
    }

    // MARK: - Public Methods

    func login(email: String, password: String) async {
        isLoading = true
        error = nil

        do {
            tokens = try await authenticateWithCognito(email: email, password: password)
            userEmail = email
            isAuthenticated = true
            saveCredentials(email: email, tokens: tokens!)
        } catch {
            self.error = error.localizedDescription
            isAuthenticated = false
        }

        isLoading = false
    }

    func logout() {
        tokens = nil
        userEmail = nil
        isAuthenticated = false
        clearCredentials()
    }

    // MARK: - Cognito Authentication

    private func authenticateWithCognito(email: String, password: String) async throws -> AuthTokens {
        let cognitoURL = URL(string: "https://cognito-idp.\(region).amazonaws.com/")!

        // Step 1: InitiateAuth with USER_PASSWORD_AUTH
        let initiateAuthBody: [String: Any] = [
            "AuthFlow": "USER_PASSWORD_AUTH",
            "ClientId": clientId,
            "AuthParameters": [
                "USERNAME": email,
                "PASSWORD": password
            ]
        ]

        var request = URLRequest(url: cognitoURL)
        request.httpMethod = "POST"
        request.setValue("application/x-amz-json-1.1", forHTTPHeaderField: "Content-Type")
        request.setValue("AWSCognitoIdentityProviderService.InitiateAuth", forHTTPHeaderField: "X-Amz-Target")
        request.httpBody = try JSONSerialization.data(withJSONObject: initiateAuthBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }

        if httpResponse.statusCode != 200 {
            if let errorResponse = try? JSONDecoder().decode(CognitoError.self, from: data) {
                throw AuthError.cognitoError(errorResponse.message ?? "Authentication failed")
            }
            throw AuthError.httpError(httpResponse.statusCode)
        }

        let authResult = try JSONDecoder().decode(CognitoAuthResponse.self, from: data)

        guard let result = authResult.AuthenticationResult else {
            throw AuthError.noAuthResult
        }

        return AuthTokens(
            idToken: result.IdToken,
            accessToken: result.AccessToken,
            refreshToken: result.RefreshToken ?? ""
        )
    }

    // MARK: - Credential Storage

    private func saveCredentials(email: String, tokens: AuthTokens) {
        let credentials = StoredCredentials(email: email, tokens: tokens)
        if let data = try? JSONEncoder().encode(credentials) {
            UserDefaults.standard.set(data, forKey: credentialsKey)
        }
    }

    private func loadStoredCredentials() {
        guard let data = UserDefaults.standard.data(forKey: credentialsKey),
              let credentials = try? JSONDecoder().decode(StoredCredentials.self, from: data) else {
            return
        }

        tokens = credentials.tokens
        userEmail = credentials.email
        isAuthenticated = true
    }

    private func clearCredentials() {
        UserDefaults.standard.removeObject(forKey: credentialsKey)
    }
}

// MARK: - Error Types

enum AuthError: LocalizedError {
    case invalidResponse
    case httpError(Int)
    case cognitoError(String)
    case noAuthResult

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Risposta non valida dal server"
        case .httpError(let code):
            return "Errore HTTP: \(code)"
        case .cognitoError(let message):
            return message
        case .noAuthResult:
            return "Autenticazione fallita"
        }
    }
}

// MARK: - Cognito Response Models

private struct CognitoAuthResponse: Codable {
    let AuthenticationResult: CognitoAuthResult?
}

private struct CognitoAuthResult: Codable {
    let IdToken: String
    let AccessToken: String
    let RefreshToken: String?
    let ExpiresIn: Int?
    let TokenType: String?
}

private struct CognitoError: Codable {
    let __type: String?
    let message: String?
}
