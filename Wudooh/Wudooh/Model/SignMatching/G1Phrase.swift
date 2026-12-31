import Foundation

struct G1Phrase: Decodable, Identifiable {
    let id, text, motion: String
    let labels: [String]

    static func load(from bundle: Bundle = .main) throws -> [G1Phrase] {
        guard let url = bundle.url(forResource: "G1Phrases", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode([G1Phrase].self, from: Data(contentsOf: url))
    }

    func frameCount() throws -> Int {
        guard let data = Data(base64Encoded: motion),
              let frames = try JSONSerialization.jsonObject(with: data) as? [[String: Any]],
              !frames.isEmpty,
              frames.allSatisfy({ $0["right"] != nil && $0["left"] != nil &&
                  $0["rightData"] != nil && $0["leftData"] != nil }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return frames.count
    }

    static func animation(for text: String, bundle: Bundle = .main) -> G1Phrase? {
        guard case let .success(message) = SignMatchingService().match(text) else { return nil }
        do {
            let matches = try load(from: bundle).filter { $0.id == message.rawValue }
            guard matches.count == 1, let phrase = matches.first else {
                throw CocoaError(.fileReadCorruptFile)
            }
            let count = try phrase.frameCount()
            #if DEBUG
            print("[G2] Loaded \(phrase.id): \(count) frames")
            #endif
            return phrase
        } catch {
            #if DEBUG
            print("[G2] Cannot load \(message.rawValue): \(error)")
            #endif
            return nil
        }
    }
}
