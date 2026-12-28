import SwiftUI
import WebKit

struct WuduhAvatarView: View {
    @State private var player = WKWebView(frame: .zero)
    @State private var problem: String?
    @Environment(\.scenePhase) private var phase
    var body: some View {
        VStack(spacing: 14) {
            Text("وضوح  ·  تجربة داخلية").font(.caption).foregroundStyle(.mint)
            Text("هل رأيت الكمبيوتر؟").font(.title2.bold())
            if let problem = problem {
                Text(problem).padding()
            } else {
                WuduhSurface(player: player, problem: $problem)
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

private struct WuduhSurface: UIViewRepresentable {
    let player: WKWebView
    @Binding var problem: String?
    func makeUIView(context: Context) -> WKWebView {
        player.isOpaque = false
        player.scrollView.isScrollEnabled = false
        do {
            let app = Bundle.main
            guard let page = app.url(forResource: "WuduhPlayer", withExtension: "html"),
                  let track = app.url(forResource: "WuduhMotion", withExtension: "json")
            else { throw CocoaError(.fileNoSuchFile) }
            let encoded = try Data(contentsOf: track).base64EncodedString()
            let script = WKUserScript(source: "window.track64='\(encoded)'", injectionTime: .atDocumentStart, forMainFrameOnly: true)
            let controller = player.configuration.userContentController
            controller.removeAllUserScripts()
            controller.addUserScript(script)
            player.loadFileURL(page, allowingReadAccessTo: page)
        } catch {
            DispatchQueue.main.async { problem = "تأكدي من إضافة WuduhPlayer.html و WuduhMotion.json إلى التطبيق" }
        }
        return player
    }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

#Preview {
    WuduhAvatarView()
}
