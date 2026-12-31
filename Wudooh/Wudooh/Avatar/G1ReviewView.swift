import SwiftUI
import WebKit

struct G1ReviewView: View {
    @State private var items: [G1Phrase] = []
    @State private var query = ""
    @State private var error = ""
    private func key(_ text: String) -> String {
        text.replacingOccurrences(of: "[ـً-ْٰ]", with: "", options: .regularExpression)
            .split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
    private var active: G1Phrase? {
        let value = key(query)
        guard !value.isEmpty else { return nil }
        return items.first { $0.labels.map { key($0) }.contains(value) }
    }
    var body: some View {
        VStack(spacing: 8) {
            Menu {
                ForEach(items) { item in
                    Button(item.labels[0]) { query = item.labels[0] }
                }
            } label: {
                Label("اختاري من الجمل المتاحة (\(items.count))", systemImage: "chevron.down")
            }.disabled(items.isEmpty)
            TextField("اكتبي سطرًا مثل قد يحتوي على الحليب", text: $query)
                .textFieldStyle(.roundedBorder).autocorrectionDisabled()
                .submitLabel(.done).padding(.horizontal)
            if !error.isEmpty {
                Text(error)
            } else if let item = active {
                G1Clip(item: item).id(item.id)
            } else {
                Spacer()
                Text(key(query).isEmpty ? "اختاري جملة للعرض" : "لا توجد مطابقة مؤكدة. راجعي الملصق.")
                Spacer()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            guard items.isEmpty else { return }
            do {
                items = try G1Phrase.load()
                query = items.first?.labels.first ?? ""
            } catch {
                self.error = "تعذر فتح G1Phrases.json من ملفات التطبيق"
            }
        }
    }
}

private struct G1Clip: View {
    let item: G1Phrase
    @State private var player = WKWebView(frame: .zero)
    @State private var problem: String?
    @Environment(\.scenePhase) private var phase
    var body: some View {
        VStack(spacing: 14) {
            Text("وضوح  ·  تجربة داخلية").font(.caption).foregroundStyle(.mint)
            Text(item.id + " · " + item.text).font(.title2.bold())
            if let problem = problem {
                Text(problem).padding()
            } else {
                G1Surface(encoded: item.motion, player: player, problem: $problem)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
            }
            HStack {
                Button("إعادة") { send("replay") }
                Button("تشغيل / إيقاف") { send("toggle") }
                Button("تغيير السرعة") { send("slow") }
            }.buttonStyle(.bordered).tint(.mint)
            Text("معاينة قيد المراجعة").font(.caption)
        }.padding().background(Color(red: 0.05, green: 0.13, blue: 0.18))
        .foregroundStyle(.white).environment(\.layoutDirection, .rightToLeft)
        .onDisappear { send("pause") }
        .onChange(of: phase) { state in if state != .active { send("pause") } }
    }
    private func send(_ command: String) {
        player.evaluateJavaScript("window.motion?.\(command)()")
    }
}

private struct G1Surface: UIViewRepresentable {
    let encoded: String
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
            player.loadFileURL(page, allowingReadAccessTo: page)
        } catch {
            DispatchQueue.main.async { problem = "تأكدي من إضافة WuduhPlayer.html و G1Phrases.json إلى التطبيق" }
        }
        return player
    }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

#Preview { G1ReviewView() }
