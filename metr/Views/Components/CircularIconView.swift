//
//  CircularIconView.swift
//  metr
//

import SwiftUI

/// A glyph in a translucent circular background — the visual used for the
/// "+" and confirm actions. Purely visual; wrap in `Button` or `Menu` for
/// interactivity.
struct CircularIconView: View {
    let systemImage: String
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.4, weight: .semibold))
            .foregroundStyle(Color.appTextPrimary)
            .frame(width: size, height: size)
            .background(Circle().fill(Color.white.opacity(0.08)))
            .overlay(Circle().stroke(Color.white.opacity(0.1), lineWidth: 1))
    }
}

#Preview {
    HStack(spacing: 16) {
        CircularIconView(systemImage: "plus")
        CircularIconView(systemImage: "checkmark", size: 36)
    }
    .padding()
    .background(Color.appBackground)
}
