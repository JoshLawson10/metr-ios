//
//  TransportButton.swift
//  metr
//

import SwiftUI

/// A circular transport control, used for both the play/pause button and
/// the previous/next buttons. `.primary` renders the larger, gradient-filled,
/// glowing button; `.secondary` renders the smaller, muted circular button.
struct TransportButton: View {
    enum Style {
        case primary
        case secondary
    }

    let systemImage: String
    let style: Style
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            icon
                .frame(width: diameter, height: diameter)
                .background(backgroundShape)
                .shadow(color: glowColor, radius: style == .primary ? 18 : 0, y: style == .primary ? 8 : 0)
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.35)
    }

    private var diameter: CGFloat { style == .primary ? 68 : 48 }

    private var icon: some View {
        Image(systemName: systemImage)
            .font(.system(size: style == .primary ? 22 : 15, weight: .semibold))
            .foregroundStyle(style == .primary ? .white : Color.appTextPrimary.opacity(0.85))
            // Optically center the play glyph, which sits slightly left of true center.
            .offset(x: systemImage == "play.fill" ? 2 : 0)
    }

    @ViewBuilder
    private var backgroundShape: some View {
        switch style {
        case .primary:
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color.appSecondary, Color.appPrimary],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        case .secondary:
            Circle()
                .fill(Color.white.opacity(0.06))
                .overlay(Circle().stroke(Color.white.opacity(0.08), lineWidth: 1))
        }
    }

    private var glowColor: Color {
        style == .primary ? Color.appPrimary.opacity(0.5) : .clear
    }
}

#Preview {
    HStack(spacing: 28) {
        TransportButton(systemImage: "chevron.left", style: .secondary) {}
        TransportButton(systemImage: "play.fill", style: .primary) {}
        TransportButton(systemImage: "chevron.right", style: .secondary) {}
    }
    .padding(40)
    .background(Color.appBackground)
}
