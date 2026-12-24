//
//  RecentViewModel.swift
//  Wudooh
//
//  Created by Lamya on 22/12/2026.
//

import UIKit
import Observation

@Observable
class RecentViewModel {
    var translations: [Translation] = []

    // المثبتة أول، وبعدها الباقي
    var sortedTranslations: [Translation] {
        translations.filter { $0.isSaved } + translations.filter { !$0.isSaved }
    }

    private let fileURL = URL.documentsDirectory.appending(path: "translations.json")
    init() {
        load()
        removeOld()
    }

    func add(_ text: String, image: UIImage?) {
        let data = image?.jpegData(compressionQuality: 0.5) ?? Data()
        translations.insert(Translation(text: text, date: .now, imageData: data), at: 0)
        save()
    }

    func toggleSave(_ item: Translation) {
        guard let index = translations.firstIndex(where: { $0.id == item.id }) else { return }
        translations[index].isSaved.toggle()
        save()
    }

    func removeOld() {
        let limit = Calendar.current.date(byAdding: .day, value: -7, to: .now)!
        translations.removeAll { !$0.isSaved && $0.date < limit }
        save()
    }

    private func save() {
        try? JSONEncoder().encode(translations).write(to: fileURL)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let items = try? JSONDecoder().decode([Translation].self, from: data) else { return }
        translations = items
    }
}
