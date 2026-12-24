import SwiftUI

struct ContentView: View {
    @State private var showSplash = true
    @State private var showOnboarding = true

    var body: some View {
        ZStack {
            if showSplash {
                SplashView()
                    .transition(.opacity)
            } else if showOnboarding {
                OnboardingView(onFinish: {
                    showOnboarding = false
                })
                .transition(.opacity)
            } else {
                // مؤقتاً إلى أن تسوين الشاشة الرئيسية
                CameraView()
                    .preferredColorScheme(.light)
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation {
                showSplash = false
            }
        }
    }
}

#Preview {
    ContentView()
}
