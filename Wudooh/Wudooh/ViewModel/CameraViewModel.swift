//
//  CameraViewModel.swift
//  Wudooh
//
//  Created by Lamya on 22/12/2026.
//
import Observation
import UIKit
import Vision

@MainActor
@Observable
class CameraViewModel {
    var image: UIImage?
    var text = ""
    var isScanning = false
    var showTranslation = false
    var showError = false

    func scan(_ data: Data) async {
        image = UIImage(data: data)
        isScanning = true
        defer { isScanning = false }

        var request = RecognizeTextRequest()
        request.recognitionLanguages = [
            Locale.Language(identifier: "ar-SA"),
            Locale.Language(identifier: "en-US")
        ]

        let results = (try? await request.perform(on: data)) ?? []
        text = results
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: " ")

        #if DEBUG
        print("[G2] OCR: \(text)")
        #endif
        if text.isEmpty {
            #if DEBUG
            print("[G2] Review required: no recognized text")
            #endif
            showError = true
        } else {
            showTranslation = true
        }
    }
}
