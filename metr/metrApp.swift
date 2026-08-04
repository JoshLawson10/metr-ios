//
//  metrApp.swift
//  metr
//
//  Created by Josh Lawson on 17/7/2026.
//

import SwiftUI

@main
struct metrApp: App {
    init() {
        FontRegistrar.registerCustomFonts()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}
