import SwiftUI
import WebKit

struct WuduhAvatarView: View {
    let history: RecentViewModel
    private let controlFont = Font.system(size: 36)
    @State private var player = WKWebView(frame: .zero)
    @State private var problem: String?
    @State private var playing = false
    @State private var ready = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        VStack(spacing: 8) {
            if let problem {
                Text(problem).padding()
            } else {
                WuduhSurface(player: player, problem: $problem, playing: $playing, ready: $ready)
                    .frame(maxWidth: 480)
                    .padding(.top, 54)
                    .padding(.bottom, 32)
            }

            HStack {
                Button {
                    send("slow")
                } label: {
                    Label("تغيير سرعة التشغيل", systemImage: "speedometer")
                        .frame(width: 44, height: 44)
                }
                .disabled(!ready)
                Spacer()
                Button {
                    send("toggle")
                } label: {
                    Label(playing ? "إيقاف مؤقت" : "تشغيل", systemImage: playing ? "pause.fill" : "play.fill")
                        .frame(width: 44, height: 44)
                }
                .disabled(!ready)
                Spacer()
                Button {
                    send("replay")
                } label: {
                    Label("إعادة", systemImage: "arrow.counterclockwise")
                        .frame(width: 44, height: 44)
                }
                .disabled(!ready)
            }
            .labelStyle(.iconOnly)
            .font(controlFont)
            .frame(maxWidth: 290)
            .tint(Color("WudoohSecondaryColor"))
        }
        .overlay(alignment: .topLeading) {
            Menu {
                NavigationLink("الجمل المتاحة", destination: WuduhPhrasesView())
                Text(verbatim: "VRM1_Constraint_Twist_Sample · pixiv Inc")
            } label: {
                Label("المزيد", systemImage: "ellipsis")
                    .frame(width: 44, height: 44)
            }
            .labelStyle(.iconOnly)
            .font(.system(size: 30))
            .tint(Color("WudoohSecondaryColor"))
            .padding(.leading, 16)
            .padding(.top, 12)
            .hidden() // Temporarily hide the More menu.
        }
        .overlay(alignment: .topTrailing) {
            NavigationLink {
                RecentlyView(viewModel: history)
            } label: {
                Label("السجل", systemImage: "clock.arrow.circlepath")
                    .labelStyle(.iconOnly)
                    .font(.system(size: 30))
                    .foregroundStyle(Color("WudoohSecondaryColor"))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .padding(.trailing, 16)
            .padding(.top, 12)
        }
        .environment(\.layoutDirection, .rightToLeft)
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
    @Binding var playing: Bool
    @Binding var ready: Bool

    final class Coordinator: NSObject, WKScriptMessageHandler {
        let surface: WuduhSurface

        init(_ surface: WuduhSurface) {
            self.surface = surface
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if let state = message.body as? Bool {
                surface.ready = true
                surface.playing = state
            } else if let error = message.body as? String {
                surface.problem = error
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.configuration.userContentController.removeScriptMessageHandler(forName: "playback")
    }

    func makeUIView(context: Context) -> WKWebView {
        player.isOpaque = false
        player.scrollView.isScrollEnabled = false
        do {
            let app = Bundle.main
            guard let page = app.url(forResource: "WuduhPlayer", withExtension: "html"),
                  let phrase = F2Phrase.defaultPhrase()
            else { throw CocoaError(.fileNoSuchFile) }
            let encoded = phrase.motion
            let script = WKUserScript(source: "window.stepEveryFrame=true;window.track64='\(encoded)'", injectionTime: .atDocumentStart, forMainFrameOnly: true)
            let controller = player.configuration.userContentController
            controller.removeAllUserScripts()
            controller.addUserScript(script)
            controller.add(context.coordinator, name: "playback")
            // Keep the standalone phrase player unchanged and reflect natural playback completion.
            let homeScript = """
            const style = document.createElement('style');
            style.textContent = '#stage{height:100vh} #msg,#credit{display:none}';
            document.head.append(style);
            window.dispatchEvent(new Event('resize'));
            const reportPlayback = () => {
                const channel = window.webkit.messageHandlers.playback;
                if (window.motion) channel.postMessage(el('play').textContent === 'إيقاف');
                else if (msg.textContent.includes('تعذر')) channel.postMessage(msg.textContent);
            };
            new MutationObserver(reportPlayback).observe(msg, {childList:true});
            reportPlayback();
            """
            controller.addUserScript(WKUserScript(source: homeScript, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
            player.loadFileURL(page, allowingReadAccessTo: page)
        } catch {
            DispatchQueue.main.async { problem = "تأكدي من إضافة WuduhPlayer.html و WuduhPhrases 2.json إلى التطبيق" }
        }
        return player
    }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

#Preview {
    WuduhAvatarView(history: RecentViewModel())
}
