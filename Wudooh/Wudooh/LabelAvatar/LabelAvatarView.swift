import SwiftUI
import WebKit

struct LabelMessage: Decodable, Identifiable { let id: Int; let text: String }
private struct Motion: Decodable { let fps: Double; let track: String; let src: String }

private func resource(_ name: String, _ ext: String) -> Data? {
    Bundle.main.url(forResource: name, withExtension: ext).flatMap { try? Data(contentsOf: $0) }
}

struct LabelAvatarView: UIViewRepresentable {
    let id: Int

    func makeUIView(context: Context) -> WKWebView {
        let web = WKWebView()
        if let page = Self.page(for: id) {
            web.loadHTMLString(page, baseURL: URL(string: "https://localhost/"))
        }
        return web
    }

    static func page(for id: Int) -> String? {
        guard let html = resource("LabelPlayer", "html").flatMap({ String(data: $0, encoding: .utf8) }),
           let data = resource("label_msg_\(id)", "json"),
           let motion = try? JSONDecoder().decode(Motion.self, from: data) else { return nil }
        return html.replacingOccurrences(of: "__TRACK__", with: motion.track)
                .replacingOccurrences(of: "__SRC__", with: motion.src)
                .replacingOccurrences(of: "__FPS__", with: String(motion.fps))
    }

    func updateUIView(_ web: WKWebView, context: Context) {}
}

struct LabelListView: View {
    private let messages = resource("label_messages", "json")
        .flatMap { try? JSONDecoder().decode([LabelMessage].self, from: $0) } ?? []

    var body: some View {
        NavigationStack {
            List(messages) { message in
                NavigationLink(message.text) {
                    VStack {
                        Text(message.text).font(.headline).padding()
                        LabelAvatarView(id: message.id)
                    }
                }
            }
            .navigationTitle("الملصقات")
        }
    }
}
