//
//  TranslationView.swift
//  Wudooh
//
//  Created by Lamya on 22/12/2026.
//
import SwiftUI
import AVKit

struct TranslationView: View {
    let image: UIImage
    let text: String
    let history: RecentViewModel
    

    @State private var player: AVPlayer?
    @State private var isExpanded = false
    private let orange = Color("WudoohSecondaryColor")

    private var isLong: Bool { text.count > 90 }

    var body: some View {
        ZStack {
            Color("WudoohPrimaryColor")
                .ignoresSafeArea()

            GeometryReader { screen in
                ScrollView {
                    card(videoHeight: max(260, screen.size.height - 250))
                        .padding()
                }
                .scrollContentBackground(.hidden)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .toolbarBackground(Color("WudoohPrimaryColor"), for: .navigationBar)
        .navigationTitle("الترجمة")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    RecentlyView(viewModel: history)
                } label: {
                    Image(systemName: "clock.arrow.circlepath")
                        .foregroundStyle(orange)
                }
            }
        }
        .onAppear {
            if let url = SignVideoService().video(for: text) {
                player = AVPlayer(url: url)
                player?.play()
            }
        }
        .onDisappear { player?.pause() }
    }

    private func card(videoHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // الصورة يمين والنص جنبها
            HStack(alignment: isExpanded ? .top : .center, spacing: 12) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 110, height: 130)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 8) {
                    Text(text)
                        .lineLimit(isExpanded ? nil : 4)

                    if isLong {
                        Button(isExpanded ? "عرض أقل" : "عرض المزيد") {
                            withAnimation { isExpanded.toggle() }
                        }
                        .font(.subheadline.bold())
                        .foregroundStyle(orange)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Rectangle()
                .fill(orange.opacity(0.3))
                .frame(height: 1)

            // الأيقونة يمين والعنوان bold
            HStack {
                Image(systemName: "video.fill")
                Text("الترجمة بلغة الإشارة:")
            }
            .font(.subheadline.bold())
            .foregroundStyle(orange)

            Group {
                if let player {
                    VideoPlayer(player: player)
                } else {
                    Text("الترجمة غير متوفرة لهذي العبارة")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.gray.opacity(0.08))
                }
            }
            .frame(height: videoHeight)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(12)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }
}
#Preview {
    NavigationStack(path: .constant([1])) {
        Color.clear
            .navigationDestination(for: Int.self) { _ in
                TranslationView(
                    image: UIImage(named: "photo1") ?? UIImage(),
                    text: "هل رأيت الكمبيوتر؟",
                    history: RecentViewModel()
                )
            }
    }
    .environment(\.layoutDirection, .rightToLeft)
}
