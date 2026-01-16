import Foundation

private let apiBaseURL = "https://cms.myfaba.com/api/v1"

class FabaAPIService {
    private let authService: AuthService

    init(authService: AuthService) {
        self.authService = authService
    }

    // MARK: - API Calls

    func fetchCharacters() async throws -> [FabaCharacter] {
        let response: CharactersResponse = try await apiRequest(endpoint: "/user/characters")
        return response.data ?? []
    }

    func fetchAudio() async throws -> [AudioGroup] {
        let response: AudioResponse = try await apiRequest(endpoint: "/user/audio")
        return response.data ?? []
    }

    func fetchAudioForCharacter(_ characterId: Int) async throws -> [AudioGroup] {
        let response: AudioResponse = try await apiRequest(endpoint: "/user/audio?characterId=\(characterId)")
        return response.data ?? []
    }

    func registerCode(_ code: String) async throws -> RegisterResponse {
        return try await apiRequest(endpoint: "/miniature/pair", method: "POST", body: ["code": code])
    }

    // MARK: - Private Helpers

    private func apiRequest<T: Codable>(
        endpoint: String,
        method: String = "GET",
        body: [String: Any]? = nil
    ) async throws -> T {
        guard let tokens = await MainActor.run(body: { authService.tokens }) else {
            throw APIError.notAuthenticated
        }

        guard let url = URL(string: apiBaseURL + endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(tokens.idToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if let body = body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        if httpResponse.statusCode != 200 {
            throw APIError.httpError(httpResponse.statusCode)
        }

        return try JSONDecoder().decode(T.self, from: data)
    }
}

// MARK: - Error Types

enum APIError: LocalizedError {
    case notAuthenticated
    case invalidURL
    case invalidResponse
    case httpError(Int)
    case decodingError

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            return "Non autenticato"
        case .invalidURL:
            return "URL non valido"
        case .invalidResponse:
            return "Risposta non valida"
        case .httpError(let code):
            return "Errore HTTP: \(code)"
        case .decodingError:
            return "Errore nel parsing dei dati"
        }
    }
}
