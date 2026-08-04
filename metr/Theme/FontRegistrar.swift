//
//  FontRegistrar.swift
//  metr
//

import CoreText
import Foundation

/// Registers the app's bundled `.ttf` files with Core Text at launch.
///
/// Fonts are registered for the current process only, so no `UIAppFonts`
/// entry in Info.plist is required.
enum FontRegistrar {
    private static var didRegister = false

    private static let fontFileNames = [
        "FiraMono-Regular",
        "FiraMono-Medium",
        "FiraMono-Bold",
        "Roboto-Regular",
        "Roboto-Medium",
        "Roboto-Bold",
    ]

    static func registerCustomFonts() {
        guard !didRegister else { return }
        didRegister = true

        for name in fontFileNames {
            guard let url = fontURL(named: name) else {
                assertionFailure("Missing bundled font resource: \(name).ttf")
                continue
            }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    private static func fontURL(named name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "ttf")
            ?? Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "Resources/Fonts")
    }
}
