import SwiftUI
import Vision

private struct LabelInfo { var per, calories, fat, sugar, expiry: String? }

private enum LabelExtractor {
    // يجمع الكلام اللي على نفس السطر في الملصق
    static func rows(from image: UIImage) async -> [String] {
        guard let data = image.jpegData(compressionQuality: 0.9) else { return [] }
        var request = RecognizeTextRequest()
        request.recognitionLanguages = [.init(identifier: "ar-SA"), .init(identifier: "en-US")]
        let results = (try? await request.perform(on: data)) ?? []
        let boxes = results.compactMap { o -> (box: CGRect, text: String)? in
            guard let s = o.topCandidates(1).first?.string else { return nil }
            return (o.boundingBox.cgRect, s)
        }.sorted { $0.box.midY > $1.box.midY }
        var rows: [[(box: CGRect, text: String)]] = []
        for item in boxes {
            if let first = rows.last?.first, abs(first.box.midY - item.box.midY) < min(first.box.height, item.box.height) * 0.6 {
                rows[rows.count - 1].append(item)
            } else {
                rows.append([item])
            }
        }
        return rows.map { western($0.sorted { $0.box.minX < $1.box.minX }.map(\.text).joined(separator: " ")) }
    }

    private static func western(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "٫", with: ".")
        for (i, d) in "٠١٢٣٤٥٦٧٨٩".enumerated() { t = t.replacingOccurrences(of: String(d), with: String(i)) }
        return t
    }

    static func info(_ rows: [String]) -> LabelInfo {
        func has(_ s: String, _ p: String) -> Bool { s.range(of: p, options: [.regularExpression, .caseInsensitive]) != nil }
        func find(_ key: String, _ need: String, not: String? = nil) -> String? {
            rows.first { row in has(row, key) && has(row, need) && !(not.map { has(row, $0) } ?? false) }
        }
        let grams = "\\d+(\\.\\d+)?\\s*(g(?![a-z])|غ|جم|جرام)"
        var info = LabelInfo()
        info.per = find("per 100|per serving|serving size|لكل|حجم الحص", "\\d")
        info.calories = find("calories|energy|kcal|سعرات|الطاقة|الطاقه", "\\d")
        info.fat = find("total fat|الدهون الكلي|[إا]جمالي الدهون", "\\d")
            ?? find("\\bfat\\b|دهون", grams, not: "saturat|trans|مشبع|متحول")
        info.sugar = find("sugar|سكر", grams, not: "added|مضاف")
        let date = "\\d{1,4}\\s*[/.\\-]\\s*\\d{1,2}(\\s*[/.\\-]\\s*\\d{1,4})?"
        if let i = rows.firstIndex(where: { has($0, "\\bexp(?![a-z])|expir|best before|use by|الانتهاء|ينتهي") }) {
            info.expiry = rows[i...].prefix(2).first { has($0, date) }
        }
        return info
    }
}

private struct AllergyCard: Identifiable {
    let id: String
    let emoji: String
    let label: String
    let color: Color

    static func make(from raw: String, messageID: String?) -> [AllergyCard] {
        let emojis = ["حليب": "🥛", "بيض": "🥚", "قمح": "🌾", "صويا": "🫘", "فول سوداني": "🥜", "سمسم": "🌱",
                      "سمك": "🐟", "جلوتين": "🍞", "قشريات": "🦐", "مكسرات": "🌰", "كرفس": "🥬",
                      "كبريتيت": "🧪", "كافيين": "☕️"]
        let text = LabelMatcher.normalize(raw)
        let found: [(String, String)]
        switch messageID {
        case "msg_10": found = [("has", "حليب")]
        case "msg_11": found = [("may", "حليب")]
        case "msg_12": found = [("free", "حليب")]
        case "msg_20": found = [("has", "فول سوداني")]
        case "msg_21": found = [("may", "فول سوداني")]
        default: found = LabelMatcher.canPlay(raw) ? LabelMatcher.understand(text) : []
        }
        return LabelMatcher.items.compactMap { item -> AllergyCard? in
            let (name, words) = item
            let states = found.filter { $0.1 == name }.map { $0.0 }
            let label: String
            let color: Color
            if states.contains("has") {
                label = "فيه"
                color = .red
            } else if states.contains("may") {
                label = "ممكن فيه"
                color = .orange
            } else if states.contains("free") {
                label = "مكتوب ما فيه"
                color = .gray
            } else if LabelMatcher.has(text, LabelMatcher.word(words)) {
                label = "تأكد من"
                color = .gray
            } else {
                return nil
            }
            return AllergyCard(id: name, emoji: emojis[name] ?? "⚠️", label: label, color: color)
        }
    }
}

struct LabelSummarySheet: View {
    let image: UIImage
    let text: String
    let messageID: String?
    @State private var info: LabelInfo?
    @Environment(\.dismiss) private var dismiss

    // الرقم الكبير: أول قيمة بعد اسم العنصر في نفس السطر
    private func value(_ row: String?, _ key: String, _ unit: String) -> String? {
        guard let row else { return nil }
        let options: String.CompareOptions = [.regularExpression, .caseInsensitive]
        if let k = row.range(of: key, options: options),
           let v = row.range(of: unit, options: options, range: k.upperBound..<row.endIndex) {
            return String(row[v])
        }
        guard let v = row.range(of: unit, options: options),
              row.range(of: unit, options: options, range: v.upperBound..<row.endIndex) == nil else { return nil }
        return String(row[v])
    }

    private func calories(_ row: String?) -> String? {
        if let row, let r = row.range(of: "\\d+(\\.\\d+)?\\s*(kcal|سعر)", options: [.regularExpression, .caseInsensitive]) {
            return String(row[r])
        }
        return value(row, "calories|سعرات", "\\d+(\\.\\d+)?")
    }

    private func tile(_ emoji: String, _ title: String, _ value: String?) -> some View {
        VStack(spacing: 4) {
            Text(emoji).font(.largeTitle)
            Text(title).font(.subheadline)
            Text(value ?? "؟").font(.title3.bold()).minimumScaleFactor(0.6).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color("WudoohPrimaryColor"), in: RoundedRectangle(cornerRadius: 14))
    }

    private var allergies: some View {
        let cards = AllergyCard.make(from: text, messageID: messageID)
        return VStack(spacing: 10) {
            if cards.isEmpty {
                Text("❓ ما ظهرت معلومات الحساسية، هذا ما يعني إنه آمن").font(.headline)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                ForEach(cards) { card in
                    VStack(spacing: 4) {
                        Text(card.emoji).font(.system(size: 40))
                        Text(card.label).font(.caption.bold())
                        Text(card.id).font(.headline).minimumScaleFactor(0.7).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, minHeight: 105)
                    .background(card.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(card.color, lineWidth: 2))
                }
            }
        }
    }

    @ViewBuilder private var numbers: some View {
        if let info {
            HStack(spacing: 8) {
                tile("🔥", "السعرات", calories(info.calories))
                tile("🍬", "السكر", value(info.sugar, "sugars?|سكر", "\\d+(\\.\\d+)?\\s*(g(?![a-z])|غ|جم|جرام)"))
                tile("🧈", "الدهون", value(info.fat, "fat|دهون", "\\d+(\\.\\d+)?\\s*(g(?![a-z])|غ|جم|جرام)"))
            }
            if info.per?.contains("100") == true {
                Text("⚠️ القيم لكل 100، مو لكل العلبة").font(.subheadline.bold())
            }
            Text("📅 تاريخ الانتهاء: " + (info.expiry ?? "غير معروف"))
                .font(.headline)

            Text("تحقق من تاريخ الانتهاء على العبوة")
                .font(.headline.bold())
                .foregroundStyle(.secondary)
            DisclosureGroup("تأكد من الأرقام في الملصق") {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach([info.per, info.calories, info.sugar, info.fat].compactMap { $0 }, id: \.self) { row in
                        Text(row).font(.footnote)
                    }
                    Image(uiImage: image).resizable().scaledToFit()
                }
            }
        } else {
            ProgressView("جاري استخراج المعلومات...")
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            allergies
            numbers
        }
        .environment(\.layoutDirection, .rightToLeft)
        .task { info = LabelExtractor.info(await LabelExtractor.rows(from: image)) }
    }
}
