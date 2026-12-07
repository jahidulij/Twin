import Foundation

enum DataTransfer {
    static let files = [
        "chat.json", "memories.json", "saved.json", "lessons.json",
        "news-saved.json", "news-texts.json", "games.json",
        "sports-prefs.json", "persona.json", "weather.json"
    ]

    struct Backup: Codable {
        var version: Int
        var created: Date
        var files: [String: Data]
    }

    enum TransferError: LocalizedError {
        case invalid
        case empty

        var errorDescription: String? {
            switch self {
            case .invalid: return "That file is not a Twin backup."
            case .empty: return "The backup contains no data to restore."
            }
        }
    }

    static var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static func makeBackup(directory: URL = DataTransfer.documents, names: [String] = DataTransfer.files) -> Data? {
        var collected: [String: Data] = [:]
        for name in names {
            if let data = try? Data(contentsOf: directory.appendingPathComponent(name)) {
                collected[name] = data
            }
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(Backup(version: 1, created: Date(), files: collected))
    }

    static func restore(
        _ data: Data,
        into directory: URL = DataTransfer.documents,
        allowed: [String] = DataTransfer.files
    ) throws -> Int {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let backup = try? decoder.decode(Backup.self, from: data), backup.version == 1 else {
            throw TransferError.invalid
        }
        var count = 0
        for (name, content) in backup.files where allowed.contains(name) {
            try content.write(to: directory.appendingPathComponent(name), options: .atomic)
            count += 1
        }
        guard count > 0 else { throw TransferError.empty }
        return count
    }

    static func deleteAll(directory: URL = DataTransfer.documents, names: [String] = DataTransfer.files) {
        for name in names {
            try? FileManager.default.removeItem(at: directory.appendingPathComponent(name))
        }
    }
}
