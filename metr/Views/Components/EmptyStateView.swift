//
//  EmptyStateView.swift
//  metr
//

import SwiftUI

/// A centered title + hint pair for empty list states.
struct EmptyStateView: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.roboto(20, weight: .medium))
                .foregroundStyle(Color.appTextSecondary)
            Text(subtitle)
                .font(.firaMono(13))
                .tracking(1)
                .foregroundStyle(Color.appTextSecondary.opacity(0.7))
        }
    }
}

#Preview {
    EmptyStateView(title: "No Songs", subtitle: "Tap the + to add a new song")
        .padding()
        .background(Color.appBackground)
}
