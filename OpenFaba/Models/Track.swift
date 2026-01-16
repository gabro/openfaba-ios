import Foundation

struct Track: Codable, Identifiable {
    let id: Int
    let order: Int
    let characterDir: String
    let character: String
    let audioUrl: String?
    let audioUrlMP3: String?
    let fileSize: Int?
    let lastUpdate: String?

    var filename: String {
        "CP\(String(format: "%02d", order)).MKI"
    }

    var fileSizeFormatted: String {
        guard let size = fileSize else { return "" }
        return "\(size / 1024) KB"
    }
}

struct AudioGroup: Codable {
    let characterDir: String
    let chapters: [Track]?
}

struct AudioResponse: Codable {
    let result: Bool
    let message: String
    let code: Int
    let data: [AudioGroup]?
}

struct RegisterResponse: Codable {
    let result: Bool
    let message: String
    let code: Int
    let data: FabaCharacter?
}
