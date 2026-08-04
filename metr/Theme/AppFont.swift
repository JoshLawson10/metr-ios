//
//  AppFont.swift
//  metr
//

import SwiftUI

/// Weights available for the app's two custom type families.
enum AppFontWeight {
    case regular
    case medium
    case bold

    fileprivate var firaMonoName: String {
        switch self {
        case .regular: "FiraMono-Regular"
        case .medium: "FiraMono-Medium"
        case .bold: "FiraMono-Bold"
        }
    }

    fileprivate var robotoName: String {
        switch self {
        case .regular: "Roboto-Regular"
        case .medium: "Roboto-Medium"
        case .bold: "Roboto-Bold"
        }
    }
}

extension Font {
    /// Fira Mono — used for the BPM readout and other technical/numeric text.
    static func firaMono(_ size: CGFloat, weight: AppFontWeight = .regular) -> Font {
        .custom(weight.firaMonoName, size: size)
    }

    /// Roboto — used for all other UI text.
    static func roboto(_ size: CGFloat, weight: AppFontWeight = .regular) -> Font {
        .custom(weight.robotoName, size: size)
    }
}
