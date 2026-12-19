import Foundation

struct Rule34Post: Decodable, Identifiable, Hashable {
    let id: String
    let fileURLString: String?
    let previewURLString: String?
    let sampleURLString: String?
    let tags: String
    let rating: String?
    let score: String?

    var fileURL: URL? { fileURLString.flatMap(URL.init(string:)) }
    var previewURL: URL? { previewURLString.flatMap(URL.init(string:)) }
    var sampleURL: URL? { sampleURLString.flatMap(URL.init(string:)) }

    var isVideo: Bool {
        guard let ext = fileURL?.pathExtension.lowercased() else { return false }
        return ["mp4", "webm", "mov", "m4v", "avi", "mkv", "ogv"].contains(ext)
    }

    var isNativePreviewableVideo: Bool {
        guard let ext = fileURL?.pathExtension.lowercased() else { return false }
        return ["mp4", "mov", "m4v"].contains(ext)
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case fileURL = "file_url"
        case previewURL = "preview_url"
        case sampleURL = "sample_url"
        case tags
        case rating
        case score
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try Self.stringOrNumber(container, forKey: .id) ?? UUID().uuidString
        fileURLString = try container.decodeIfPresent(String.self, forKey: .fileURL)
        previewURLString = try container.decodeIfPresent(String.self, forKey: .previewURL)
        sampleURLString = try container.decodeIfPresent(String.self, forKey: .sampleURL)
        tags = try container.decodeIfPresent(String.self, forKey: .tags) ?? ""
        rating = try container.decodeIfPresent(String.self, forKey: .rating)
        score = try Self.stringOrNumber(container, forKey: .score)
    }

    private static func stringOrNumber<Key: CodingKey>(
        _ container: KeyedDecodingContainer<Key>,
        forKey key: Key
    ) throws -> String? {
        if let value = try? container.decode(String.self, forKey: key) {
            return value
        }
        if let value = try? container.decode(Int.self, forKey: key) {
            return String(value)
        }
        return nil
    }
}
