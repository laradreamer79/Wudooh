//
//  TranslationCard.swift
//  Wudooh
//
//  Created by Lamya on 22/12/2026.
//
import SwiftUI

struct TranslationCard: View {
    let item: Translation
    let history: RecentViewModel
    private let orange = Color("WudoohSecondaryColor")

    var body: some View {
        NavigationLink {
            TranslationView(image: UIImage(data: item.imageData) ?? UIImage(),
                            text: item.text,
                            history: history)
        } label: {
            card
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            Button {
                history.toggleSave(item)
            } label: {
                Image(systemName: item.isSaved ? "bookmark.fill" : "bookmark")
                    .foregroundStyle(orange)
                    .frame(width: 44, height: 44)
            }
            .padding(6)
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(item.date.formatted(
                .dateTime.day().month(.wide).year()
                .locale(Locale(identifier: "ar_SA@calendar=gregorian"))
            ))
            .font(.subheadline)
            .frame(height: 32)

            Rectangle()
                .fill(orange.opacity(0.3))
                .frame(height: 1)

            HStack(alignment: .center, spacing: 12) {
                Image(uiImage: UIImage(data: item.imageData) ?? UIImage())
                    .resizable()
                    .scaledToFill()
                    .frame(width: 100, height: 75)
                    .background(Color.gray.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                Text(item.text)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            // الأيقونة يمين
            HStack {
                Image(systemName: "video.fill")
                    .foregroundStyle(orange)
                Text("مشاهدة ترجمة لغة الإشارة")
                Spacer()
                Image(systemName: "chevron.forward")
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
        }
        .padding(12)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }
}

