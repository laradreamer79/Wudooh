//
//  HistoryView.swift
//  Wudooh
//
//  Created by Lamya on 22/12/2026.
//
import SwiftUI

struct RecentlyView: View {
    let viewModel: RecentViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                ForEach(viewModel.sortedTranslations) { item in
                    TranslationCard(item: item, history: viewModel)
                }

                // تنبيه الـ٧ أيام
                HStack {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundStyle(Color("WudoohSecondaryColor"))
                    Text("يتم حفظ ترجماتك الأخيرة لمدة ٧ أيام، والمثبتة تبقى حتى تلغي تثبيتها.")
                        .foregroundStyle(.secondary)
                }
                .font(.caption)
            }
            .padding()
            .frame(maxWidth: .infinity)
            // يحرك الكرت لمكانه لما تثبتينه
            .animation(.default, value: viewModel.sortedTranslations.map(\.id))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color("WudoohPrimaryColor").ignoresSafeArea())
        .toolbarBackground(Color("WudoohPrimaryColor"), for: .navigationBar)
        .navigationTitle("الترجمات الأخيرة")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { viewModel.removeOld() }
    }
}

#Preview {
    NavigationStack {
        RecentlyView(viewModel: RecentViewModel())
    }
    .environment(\.layoutDirection, .rightToLeft)
}
