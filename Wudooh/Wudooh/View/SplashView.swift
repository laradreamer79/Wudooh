import SwiftUI

struct SplashView: View {
    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 32) {
                Image("WudoohLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 220)
                    .accessibilityHidden(true)

                Text("وضوح")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.accent)
            }
        }
    }
}

#Preview {
    SplashView()
}
