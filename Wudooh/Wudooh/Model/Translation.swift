//
//  Translation.swift
//  Wudooh
//
//  Created by Lamya on 22/12/2026.
//
import Foundation

struct Translation: Identifiable, Codable {
    var id = UUID()
    let text: String
    let date: Date
    let imageData: Data
    var isSaved = false
}
