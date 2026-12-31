import SwiftUI
import WebKit

struct F2Phrase: Decodable, Identifiable {
    let id, text, motion: String

    // Temporary demo: select the first bundled animation independently of OCR.
    static func defaultPhrase() -> F2Phrase? {
        guard let phrase = bundledPhrases()?.first,
              let motion = Data(base64Encoded: phrase.motion),
              let frames = try? JSONSerialization.jsonObject(with: motion) as? [Any],
              !frames.isEmpty else {
            #if DEBUG
            print("Unable to load the first animation from WuduhPhrases 2.json")
            #endif
            return nil
        }
        #if DEBUG
        print("Loaded phrase: \(phrase.text) • Frame count: \(frames.count)")
        #endif
        return phrase
    }

    private static func bundledPhrases() -> [F2Phrase]? {
        guard let url = Bundle.main.url(forResource: "WuduhPhrases 2", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let phrases = try? JSONDecoder().decode([F2Phrase].self, from: data) else {
            return nil
        }

        return phrases
    }

    static func matchingPhrase(for text: String) -> F2Phrase? {
        guard let phrases = bundledPhrases() else { return nil }
        // OCR can split words or omit Arabic diacritics and hamzas.
        func normalized(_ value: String) -> String {
            value.replacingOccurrences(of: "[ً-ْٰ]", with: "", options: .regularExpression)
                .replacingOccurrences(of: "[أإآ]", with: "ا", options: .regularExpression)
                .replacingOccurrences(of: "ة", with: "ه")
                .filter { $0.isLetter || $0.isNumber }
                .replacingOccurrences(of: "ـ", with: "")
        }
        let input = normalized(text)
        guard !input.isEmpty else { return nil }
        return phrases.first { normalized($0.text) == input }
    }
}

struct WuduhPhrasesView: View {
    @State private var items: [F2Phrase] = []
    @State private var query = ""
    @State private var error = ""
    private func key(_ text: String) -> String {
        text.replacingOccurrences(of: "[ـً-ْٰ؟?!،.,؛:]", with: "", options: .regularExpression)
            .split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
    private var active: F2Phrase? {
        let value = key(query)
        guard !value.isEmpty else { return nil }
        return items.first { key($0.text) == value }
    }
    var body: some View {
        VStack(spacing: 8) {
            Menu {
                ForEach(items) { item in
                    Button(item.text) { query = item.text }
                }
            } label: {
                Label("اختاري من الجمل المتاحة (\(items.count))", systemImage: "chevron.down")
            }.disabled(items.isEmpty)
            TextField("اكتبي جملة من القائمة", text: $query)
                .textFieldStyle(.roundedBorder).autocorrectionDisabled()
                .submitLabel(.done).padding(.horizontal)
            if !error.isEmpty {
                Text(error)
            } else if let item = active {
                F2Clip(item: item).id(item.id)
            } else {
                Spacer()
                Text(key(query).isEmpty ? "اختاري جملة للعرض" : "هذه الجملة غير متوفرة حاليًا")
                Spacer()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            guard items.isEmpty else { return }
            do {
                guard let url = Bundle.main.url(forResource: "WuduhPhrases", withExtension: "json")
                    else { throw CocoaError(.fileNoSuchFile) }
                items = try JSONDecoder().decode([F2Phrase].self, from: Data(contentsOf: url))
                if let demo = F2Phrase.defaultPhrase() {
                    items.removeAll { $0.id == demo.id }
                    items.insert(demo, at: 0)
                }
                query = items.first?.text ?? ""
            } catch {
                self.error = "تعذر فتح WuduhPhrases.json من ملفات التطبيق"
            }
        }
    }
}

struct F2Clip: View {
    var embedded = false
    let item: F2Phrase
    @State private var player = WKWebView(frame: .zero)
    @State private var problem: String?
    @Environment(\.scenePhase) private var phase
    var body: some View {
        VStack(spacing: 14) {
            if !embedded {
                Text("وضوح  ·  تجربة داخلية").font(.caption).foregroundStyle(.black.opacity(0.7))
                Text(item.text).font(.title2.bold())
            }
            if let problem = problem {
                Text(problem).padding()
            } else {
                F2Surface(encoded: item.motion, autoplay: embedded, player: player, problem: $problem)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
            }
            HStack {
                Button("إعادة") { send("replay") }
                Button("تشغيل / إيقاف") { send("toggle") }
                Button("تغيير السرعة") { send("slow") }
            }.buttonStyle(.bordered).tint(Color("WudoohSecondaryColor"))
            if !embedded { Text("معاينة قيد المراجعة").font(.caption) }
        }.padding().background(Color("WudoohPrimaryColor"))
        .foregroundStyle(.black).environment(\.layoutDirection, .rightToLeft)
        .onDisappear { send("pause") }
        .onChange(of: phase) { state in if state != .active { send("pause") } }
    }
    private func send(_ command: String) {
        player.evaluateJavaScript("window.motion?.\(command)()")
    }
}

private struct F2Surface: UIViewRepresentable {
    let encoded: String
    let autoplay: Bool
    let player: WKWebView
    @Binding var problem: String?
    func makeUIView(context: Context) -> WKWebView {
        player.isOpaque = false
        player.scrollView.isScrollEnabled = false
        do {
            let app = Bundle.main
            guard let page = app.url(forResource: "WuduhPlayer", withExtension: "html")
            else { throw CocoaError(.fileNoSuchFile) }
            guard Data(base64Encoded: encoded) != nil else { throw CocoaError(.fileReadCorruptFile) }
            let script = WKUserScript(source: "window.track64='\(encoded)'", injectionTime: .atDocumentStart, forMainFrameOnly: true)
            let controller = player.configuration.userContentController
            controller.removeAllUserScripts()
            controller.addUserScript(script)
            let playback = WKUserScript(
                source: "window.stepEveryFrame = true; window.autoplayTranslation = \(autoplay);",
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
            controller.addUserScript(playback)
            player.loadFileURL(page, allowingReadAccessTo: page)
        } catch {
            DispatchQueue.main.async { problem = "تأكدي من إضافة WuduhPlayer.html وملف الحركات إلى التطبيق" }
        }
        return player
    }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

#Preview {
    WuduhPhrasesView()
}
