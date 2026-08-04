//
//  AppColor.swift
//  metr
//

import SwiftUI

/// Semantic color palette backed by `Assets.xcassets/Colors`.
///
/// Named `app*` (rather than the raw asset names) to avoid colliding with
/// SwiftUI's own `Color.primary` / `Color.secondary` semantic colors.
extension Color {
    static let appPrimary = Color("Primary")
    static let appSecondary = Color("Secondary")
    static let appBackground = Color("Background")
    static let appTextPrimary = Color("TextPrimary")
    static let appTextSecondary = Color("TextSecondary")
}
