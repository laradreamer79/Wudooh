import SwiftUI

private struct LabelRule: Decodable { let id: Int?; let when: String; let kind: String; let text: String }
struct LabelResult { let text: String; let avatar: Int? }

enum LabelMatcher {
    static let items: [(String, String)] = [
        ("حليب", "حليب|milk"), ("بيض", "بيض|eggs?"), ("قمح", "قمح|wheat"), ("صويا", "صويا|soya?|soybeans?"),
        ("فول سوداني", "فول (?:ال)?سوداني|peanuts?"), ("سمسم", "سمسم|sesame"), ("سمك", "سمك|اسماك|fish"),
        ("جلوتين", "جلوتين|غلوتين|قلوتين|gluten"), ("قشريات", "قشريات|روبيان|crustaceans?|shrimps?"),
        ("مكسرات", "مكسرات|(?:tree )?nuts"), ("كرفس", "كرفس|celery"),
        ("كبريتيت", "كبريتيت|sul(?:ph|f)ites?|sulphits"), ("كافيين", "كافيين|caffeine")]
    private static let storage = [("مبرد", "يحفظ مبرد|يحفظ في الثلاجه|keep refrigerated"),
                                  ("مجمد", "يحفظ مجمد|يحفظ في الفريزر|keep frozen"),
                                  ("جاف", "مكان (?:بارد وجاف|جاف وبارد)|cool,? (?:and )?dry place")]
    private static let triggers = "(?<may>(?:قد|ممكن|ربما) [يت]حتوي|may (?:also )?contain|traces of)|(?<free>خالي? من|لا [يت]حتوي|بدون|free from|does not contain)|(?<has>[يت]حتوي|contains)"

    static func word(_ w: String) -> String { "(?<!\\w)و?(?:ال)?(?:\(w))(?!\\w)" }
    static func has(_ s: String, _ p: String) -> Bool { s.range(of: p, options: .regularExpression) != nil }

    static func normalize(_ text: String) -> String {
        var t = text.lowercased().replacingOccurrences(of: "[\\u064B-\\u0652\\u0640]", with: "", options: .regularExpression)
        for (a, b) in [("أ", "ا"), ("إ", "ا"), ("آ", "ا"), ("ى", "ي"), ("ة", "ه")] {
            t = t.replacingOccurrences(of: a, with: b)
        }
        return t.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func understand(_ text: String) -> [(String, String)] {
        guard let regex = try? NSRegularExpression(pattern: triggers) else { return [] }
        var found: [(String, String)] = []
        for part in text.split(whereSeparator: { ".!؟".contains($0) }).map(String.init) {
            let ns = part as NSString
            let marks = regex.matches(in: part, range: NSRange(location: 0, length: ns.length))
            for (i, mark) in marks.enumerated() {
                let start = mark.range.location + mark.range.length
                let end = i + 1 < marks.count ? marks[i + 1].range.location : ns.length
                var span = ns.substring(with: NSRange(location: start, length: end - start))
                let status = ["may", "free", "has"].first { mark.range(withName: $0).location != NSNotFound } ?? "has"
                if status != "free" {
                    for (name, words) in items where has(span, word(words)) { found.append((status, name)) }
                    continue
                }
                // النفي ينطبق بس على الكلمات اللي بعده مباشرة
                span = span.replacingOccurrences(of: "^\\s*(?:علي |من )?", with: "", options: .regularExpression)
                var matched = true
                while matched {
                    matched = false
                    span = span.replacingOccurrences(of: "^[\\s،,:]*(?:and |or |او |و )?", with: "", options: .regularExpression)
                    for (name, words) in items {
                        if let r = span.range(of: "^" + word(words), options: .regularExpression) {
                            found.append(("free", name))
                            span.removeSubrange(r)
                            matched = true
                            break
                        }
                    }
                }
            }
        }
        return found
    }

    // Only extend G1 for complete standalone declarations and storage instructions.
    static func canPlay(_ raw: String) -> Bool {
        guard !raw.contains("…"), !raw.contains("...") else { return false }
        let text = normalize(raw)
        let declaration = #"^(?:(?:قد )?[يت]حتوي علي (?:ال)?(?:بيض|قمح|صويا|كرفس|كافيين)|(?:contains|may contain) (?:eggs?|wheat|soya?|soybeans?|celery|caffeine))[.!]?$"#
        let instruction = #"^(?:يحفظ (?:مبردا?|مجمدا?|في الثلاجه|في الفريزر|في مكان (?:بارد وجاف|جاف وبارد))|keep (?:refrigerated|frozen)|store in a cool,? (?:and )?dry place)[.!]?$"#
        guard has(text, declaration) || has(text, instruction) else { return false }
        return results(for: raw).compactMap(\.avatar).count == 1
    }

    static func results(for raw: String) -> [LabelResult] {
        guard let url = Bundle.main.url(forResource: "label_rules", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let rules = try? JSONDecoder().decode([LabelRule].self, from: data) else {
            return [LabelResult(text: "ما قدرت أتأكد، اقرأ الملصق", avatar: nil)]
        }
        func result(_ r: LabelRule) -> LabelResult { LabelResult(text: r.text, avatar: r.id) }
        let text = normalize(raw)
        let found = understand(text)
        var out: [LabelResult] = []
        var seen = Set<String>()
        for (status, item) in found where seen.insert(status + item).inserted {
            let hits = rules.filter { r in
                if !r.when.contains(item) || r.kind.hasPrefix("تاريخ") { return false }
                if item == "كافيين" { return status == "has" && r.kind == "كافيين" }
                if status == "may" { return r.when.contains("قد يحتوي") }
                if status == "free" { return r.when.contains("خالي من") }
                return r.when.contains("يحتوي") && !r.when.contains("قد يحتوي")
            }
            out += hits.isEmpty ? [LabelResult(text: "لقيت عبارة عن \(item)، اقرأ الملصق", avatar: nil)] : hits.map(result)
        }
        for (name, words) in items where name != "كافيين" && !found.contains(where: { $0.1 == name }) && has(text, word(words)) {
            out.append(LabelResult(text: "لقيت كلمة \(name) في الملصق، تأكد منه", avatar: nil))
        }
        if found.isEmpty && !storage.contains(where: { has(text, $0.1) }) {
            out += rules.filter { $0.when.contains("ما ظهرت معلومات") }.map(result)
        }
        for (key, pattern) in storage where has(text, pattern) {
            out += rules.filter { $0.kind == "حفظ" && $0.when.contains(key) }.map(result)
        }
        return out
    }
}

struct LabelSequenceView: View {
    let text: String
    @State private var index = 0

    // مدة الحركة عشان ننتقل بعد ما تخلص
    private func seconds(for id: Int?) -> Double {
        struct Motion: Decodable { let fps: Double; let track: String }
        guard let id,
              let url = Bundle.main.url(forResource: "label_msg_\(id)", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let motion = try? JSONDecoder().decode(Motion.self, from: data),
              let track = Data(base64Encoded: motion.track),
              let frames = try? JSONSerialization.jsonObject(with: track) as? [Any]
        else { return 4 }
        return Double(frames.count) / motion.fps + 2
    }

    var body: some View {
        let results = LabelMatcher.results(for: text)
        VStack(spacing: 10) {
            if results.indices.contains(index) {
                let item = results[index]
                Text(item.text).font(.headline).multilineTextAlignment(.center)
                if let id = item.avatar {
                    LabelAvatarView(id: id).id(id).clipShape(RoundedRectangle(cornerRadius: 14))
                } else {
                    Text("ما فيه حركة لهذي العبارة").foregroundStyle(.secondary).frame(maxHeight: .infinity)
                }
                HStack {
                    Button("السابق") { index -= 1 }.disabled(index == 0)
                    Text("\(index + 1) / \(results.count)")
                    Button("التالي") { index += 1 }.disabled(index == results.count - 1)
                }
                Button("إعادة من البداية") { index = 0 }
                Text("قراءة آلية، تأكد من الملصق").font(.caption).foregroundStyle(.secondary)
            }
        }
        .task(id: index) {
            guard results.indices.contains(index), index < results.count - 1 else { return }
            do { try await Task.sleep(for: .seconds(seconds(for: results[index].avatar))) } catch { return }
            index += 1
        }
    }
}
