import Foundation
import Testing
@testable import SignMatching

private let service = SignMatchingService()

@Test(arguments: [
    ("تحذير – يحتوي على: الحليب!", "msg_10"),
    ("يحتوي على حليب", "msg_10"),
    ("معلومات الحساسية: يَحْتَوِي عَلَى الحَلِيب.", "msg_10"),
    ("يحتوى هذا المنتج علي الحليب", "msg_10"),
    ("قَدْ\nيحتوي على: الحليب", "msg_11"),
    ("قديحتوي على حليب", "msg_11"),
    ("خَالٍ مِنَ الحَلِيب", "msg_12"),
    ("خالية من حليب", "msg_12"),
    ("يحتوي على فول سوداني", "msg_20"),
    ("هذا المنتج يحتوي على الفول السـودانى", "msg_20"),
    ("تحذير: قد يحتوي المنتج على الفول السوداني.", "msg_21"),
    ("قد تحتوي على فول\nسوداني", "msg_21")
])
func supported(text: String, id: String) throws {
    #expect(try service.match(text).get().rawValue == id)
}

@Test(arguments: [
    "يحتوي على حليب...", "قد يحتوي على فول سوداني…", "لا يحتوي على فول سوداني",
    "", "حليب", "يحتوي على", "قد يحتوي", "قد يحتوي على فول", "خالي من",
    "لا يحتوي على الحليب", "لايحتوي على حليب", "ليس خالياً من الحليب",
    "قد لا يحتوي على حليب", "غير خال من الحليب", "بدون حليب", "خالي من الفول السوداني",
    "هل يحتوي على حليب؟", "يحتوي على حليب؟", "ربما يحتوي على حليب",
    "قد يحتوي على آثار حليب", "يحتوي على حليب جوز الهند", "يحتوي على فول الصويا",
    "يحتوي على حليب وفول سوداني", "يحتوي على الحليب، والبيض",
    "خالي من الحليب، يحتوي على حليب", "يحتوي على حليب. قد يحتوي على الحليب",
    "قد يحتوي على فول سوداني\nيحتوي على حليب", "يحتوي على حليب / قد يحتوي",
    "هل رأيت الكمبيوتر؟", "ممنوع الدخول"
])
func reviewRequired(_ text: String) {
    if case .success = service.match(text) { Issue.record("Unexpected animation for \(text)") }
}

@Test func bundledLabels() throws {
    let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Wudooh/Avatar/G1Phrases.json")
    let phrases = try JSONDecoder().decode([G1Phrase].self, from: Data(contentsOf: file))
    #expect(Set(phrases.map(\.id)) == Set(SignMatchingService.Message.allCases.map(\.rawValue)))
    let counts = ["msg_10": 193, "msg_11": 232, "msg_12": 193, "msg_20": 247, "msg_21": 495]
    #expect(phrases.count == counts.count)
    for phrase in phrases {
        for label in phrase.labels {
            #expect(try service.match(label).get().rawValue == phrase.id)
        }
        #expect(try phrase.frameCount() == counts[phrase.id])
    }
}
