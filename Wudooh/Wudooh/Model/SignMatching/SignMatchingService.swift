import Foundation

struct SignMatchingService {
    enum Message: String, CaseIterable {
        case containsMilk = "msg_10"
        case mayContainMilk = "msg_11"
        case milkFree = "msg_12"
        case containsPeanuts = "msg_20"
        case mayContainPeanuts = "msg_21"
    }

    enum Failure: Error, Equatable {
        case empty, uncertain, negated, multipleOrConflicting, incompleteOrUnsupported
    }

    func normalize(_ text: String) -> String {
        text.precomposedStringWithCompatibilityMapping
            .replacingOccurrences(of: "[ـً-ٰٟ\\u200E\\u200F\\u061C]", with: "", options: .regularExpression)
            .replacingOccurrences(of: "[أإآٱ]", with: "ا", options: .regularExpression)
            .replacingOccurrences(of: "[ىی]", with: "ي", options: .regularExpression)
            .replacingOccurrences(of: "[،,.:؛;!()–—«»“”\\\"\\s\\u200B-]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func match(_ text: String) -> Result<Message, Failure> {
        let normalized = normalize(text)
        #if DEBUG
        print("[G2] Normalized: \(normalized)")
        #endif
        // An ellipsis can indicate a cropped list of allergens.
        let result: Result<Message, Failure> = text.contains("…") || text.contains("...")
            ? .failure(.uncertain) : classify(normalized)
        #if DEBUG
        switch result {
        case .success(let message): print("[G2] Matched: \(message.rawValue)")
        case .failure(let reason): print("[G2] Review required: \(reason)")
        }
        #endif
        return result
    }

    private func classify(_ text: String) -> Result<Message, Failure> {
        guard !text.isEmpty else { return .failure(.empty) }
        let words = text.split(separator: " ")
        if words.contains(where: { ["لا", "ليس", "ليست", "غير", "بدون", "لم", "لن", "ما"].contains($0) }) {
            return .failure(.negated)
        }
        if text.contains("?") || text.contains("؟") || words.contains("هل") {
            return .failure(.uncertain)
        }

        // Compare the entire declaration, never a substring. Even an unfamiliar
        // modifier or an extra allergen must prevent a positive classification.
        var declaration = text.replacingOccurrences(of: " ", with: "")
        for heading in ["معلوماتالحساسية", "مسبباتالحساسية", "تحذيرالحساسية", "تحذير", "تنبيه", "المكونات"] {
            if declaration.hasPrefix(heading) {
                declaration.removeFirst(heading.count)
                break
            }
        }
        for subject in ["هذاالمنتج", "المنتج"] where declaration.hasPrefix(subject) {
            declaration.removeFirst(subject.count)
            break
        }

        let markers = ["يحتوي", "تحتوي", "خال"]
        let count = markers.reduce(0) { $0 + declaration.components(separatedBy: $1).count - 1 }
        if count > 1 { return .failure(.multipleOrConflicting) }

        let milk = ["حليب", "الحليب"]
        let peanuts = ["فولسوداني", "الفولالسوداني", "فولالسوداني", "الفولسوداني"]
        for prefix in ["خاليمن", "خالمن", "خاليةمن", "خاليهمن"] {
            if milk.contains(where: { declaration == prefix + $0 }) {
                return .success(.milkFree)
            }
        }

        let possible = declaration.hasPrefix("قد")
        if possible { declaration.removeFirst(2) }
        for verb in ["يحتوي", "تحتوي"] {
            for subject in ["", "المنتج", "هذاالمنتج"] {
                let prefix = verb + subject + "علي"
                guard declaration.hasPrefix(prefix) else { continue }
                let allergen = String(declaration.dropFirst(prefix.count))
                if milk.contains(allergen) {
                    return .success(possible ? .mayContainMilk : .containsMilk)
                }
                if peanuts.contains(allergen) {
                    return .success(possible ? .mayContainPeanuts : .containsPeanuts)
                }
            }
        }
        return .failure(.incompleteOrUnsupported)
    }
}
