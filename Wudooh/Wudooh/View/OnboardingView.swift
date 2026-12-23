import SwiftUI

struct OnboardingView: View {
    var onFinish: () -> Void
    @State private var viewModel = OnboardingViewModel()

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 24) {
                // تخطي (يظهر في أول صفحة فقط)
                HStack {
                    Button("تخطي", action: onFinish)
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                        .opacity(viewModel.isLastPage ? 0 : 1)
                        .disabled(viewModel.isLastPage)
                        .accessibilityHidden(viewModel.isLastPage)
                    Spacer()
                }

                TabView(selection: $viewModel.currentPage) {
                    firstPage.tag(0)
                    secondPage.tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // النقاط الثلاث مثل التصميم
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle().frame(width: 6, height: 6)
                    }
                }
                .foregroundStyle(.gray)
                .accessibilityHidden(true)

                Button(viewModel.isLastPage ? "ابدأ الآن" : "التالي") {
                    if viewModel.isLastPage {
                        onFinish()
                    } else {
                        withAnimation { viewModel.next() }
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(.horizontal, 30)
            .padding(.bottom, 16)
        }
    }

    private var firstPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Image("photo2")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 40)
                    .accessibilityHidden(true)

                Text("من الصورة إلى لغة الإشارة")
                    .font(.title3.bold())

                Text("التقط صورة من أي مكان وسيتم ترجمتها الى لغة الإشارة")
                    .font(.callout)
            }
            .foregroundStyle(Theme.accent)
            .padding(.top, 20)
        }
    }

    private var secondPage: some View {
        ScrollView {
            VStack(spacing: 18) {
                featureCard("التقط صورة او اختر من المعرض", icon: "camera.fill")
                featureCard("سيتم ترجمتها إلى فيديو بلغة الاشارة", icon: "play.rectangle.fill")
                featureCard("يمكنك حفظها او الرجوع إليها لاحقًا", icon: "bookmark.fill")
            }
            .padding(.top, 60)
            .padding(.horizontal, 4)
        }
    }

    private func featureCard(_ title: LocalizedStringKey, icon: String) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Image(systemName: icon)
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Theme.accent, in: Circle())
                .accessibilityHidden(true)
        }
        .padding(14)
        .frame(minHeight: 84)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))
        .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    OnboardingView(onFinish: {})
        .environment(\.layoutDirection, .rightToLeft)
}
