import Foundation

struct FabaCharacter: Codable, Identifiable {
    let id: Int
    let active: Bool
    let characterId: Int
    let characterContentId: Int
    let title: String
    let description: String
    let characterDir: String
    let characterImage: String?
    let daCharacterImage: String?
    let languageCode: String

    var normalizedDir: String {
        // K128 -> K0128
        guard let match = characterDir.range(of: #"^K(\d+)$"#, options: .regularExpression) else {
            return characterDir
        }
        let number = characterDir.dropFirst()
        return "K" + String(format: "%04d", Int(number) ?? 0)
    }

    var displayImage: URL? {
        if let urlString = daCharacterImage ?? characterImage {
            return URL(string: urlString)
        }
        return nil
    }
}

struct CharactersResponse: Codable {
    let result: Bool
    let message: String
    let code: Int
    let data: [FabaCharacter]?
}
