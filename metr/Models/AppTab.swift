//
//  AppTab.swift
//  metr
//

import Foundation

/// The destinations available from the floating bottom tab bar.
enum AppTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case setlist = "Setlist"
    case library = "Library"

    var id: String { rawValue }

    var title: String { rawValue }

    var systemImage: String {
        switch self {
        case .home: "metronome.fill"
        case .setlist: "music.note.list"
        case .library: "books.vertical.fill"
        }
    }
}
