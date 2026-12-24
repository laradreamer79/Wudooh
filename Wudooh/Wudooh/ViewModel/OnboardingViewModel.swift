import Observation

@Observable
final class OnboardingViewModel {
    var currentPage = 0
    let pageCount = 2

    var isLastPage: Bool { currentPage == pageCount - 1 }
    var buttonTitle: String { isLastPage ? "ابدأ الآن" : "التالي" }

    func next(onFinish: () -> Void) {
        if isLastPage {
            onFinish()
        } else {
            currentPage += 1
        }
    }
}
