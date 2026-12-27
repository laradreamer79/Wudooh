import SwiftUI

struct OnboardingView: View {
    var onFinish: () -> Void
    @State private var viewModel = OnboardingViewModel()

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 24) {
                HStack {
                    if !viewModel.isLastPage {
                        Button(action: onFinish) {
                            Text("تخطي")
                                .font(.body)
                                .foregroundStyle(Theme.secondaryText)
                                .padding(.horizontal, 16)
                                .frame(minHeight: 44)
                                .glassEffect(.regular.interactive(), in: .capsule)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
                .frame(minHeight: 44)
                .padding(.horizontal, 24)

                TabView(selection: $viewModel.currentPage) {
                    page { firstPage }.tag(0)
                    page { secondPage }.tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                pageDots

                Button {
                    withAnimation {
                        viewModel.next(onFinish: onFinish)
                    }
                } label: {
                    Text(viewModel.buttonTitle)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: 338, minHeight: 52)
                        .glassEffect(
                            .regular.tint(Theme.accent).interactive(),
                            in: .rect(cornerRadius: 14)
                        )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 24)
            }
            .padding(.bottom, 16)
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func page<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        let view = content()
        return GeometryReader { geometry in
            ScrollView {
                view
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
        }
    }

    private var firstPage: some View {
        VStack(spacing: 32) {
            Image("OnboardingImage") // غيريه لاسم الصورة في Assets
                .resizable()
                .scaledToFit()
                .accessibilityLabel("تحويل صورة إلى ترجمة بلغة الإشارة")

            VStack(alignment: .leading, spacing: 12) {
                Text("من الصورة إلى لغة الإشارة")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)

                Text("التقط صورة من أي مكان وسيتم ترجمتها الى لغة الإشارة")
                    .font(.body)
            }
            .foregroundStyle(Theme.accent)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var secondPage: some View {
        VStack(spacing: 32) {
            featureCard(icon: "camera", text: "التقط صورة او اختر من المعرض")
            featureCard(icon: "play.rectangle.fill", text: "سيتم ترجمتها إلى فيديو بلغة الاشارة")
            featureCard(icon: "bookmark.fill", text: "يمكنك حفظها او الرجوع إليها لاحقًا")
        }
    }

    private func featureCard(icon: String, text: String) -> some View {
        HStack(spacing: 12) {
            Text(text)
                .font(.body)
                .foregroundStyle(Theme.accent)
                .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Theme.accent, in: Circle())
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 18)
        .frame(maxWidth: 338, minHeight: 100)
        .glassEffect(.regular.tint(.white.opacity(0.7)), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private var pageDots: some View {
        HStack(spacing: 8) {
            ForEach(0..<viewModel.pageCount, id: \.self) { index in
                Circle()
                    .fill(index == viewModel.currentPage
                          ? Theme.accent
                          : Theme.secondaryText.opacity(0.5))
                    .frame(width: 8, height: 8)
            }
        }
        .animation(.easeInOut, value: viewModel.currentPage)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("الصفحة \(viewModel.currentPage + 1) من \(viewModel.pageCount)")
    }
}

#Preview {
    OnboardingView(onFinish: {})
}
