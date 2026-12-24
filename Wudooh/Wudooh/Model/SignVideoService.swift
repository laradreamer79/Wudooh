//
//  SignVideoService.swift
//  Wudooh
//
//  Created by Lamya on 22/12/2026.
//
import Foundation

struct SignVideoService {
    let videos = [
        "ادفع الذراع للخروج": "push_exit",
        "ممنوع الدخول": "no_entry"
    ]

    func video(for text: String) -> URL? {
        for (phrase, name) in videos where text.contains(phrase) {
            return Bundle.main.url(forResource: name, withExtension: "mp4")
        }
        return nil
    }
}
