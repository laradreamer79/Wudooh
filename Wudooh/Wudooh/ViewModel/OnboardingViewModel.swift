import Foundation
import Observation

@Observable
final class OnboardingViewModel {
    var currentPage = 0
    let lastPage = 1

    var isLastPage: Bool { currentPage == lastPage }

    func next() {
        if currentPage < lastPage {
            currentPage += 1
        }
    }
}
