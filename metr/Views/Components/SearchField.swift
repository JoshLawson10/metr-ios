//
//  SearchField.swift
//  metr
//

import SwiftUI

/// A custom-styled search field (native `TextField`, app-themed chrome) —
/// used instead of `.searchable` so it matches the app's dark, rounded
/// visual language rather than the system search bar.
struct SearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color.appTextSecondary)

            TextField("Search", text: $text)
                .font(.roboto(16))
                .foregroundStyle(Color.appTextPrimary)

            if text.isEmpty {
                Image(systemName: "mic.fill")
                    .foregroundStyle(Color.appTextSecondary)
            } else {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.appTextSecondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Capsule().fill(Color.white.opacity(0.06)))
    }
}

#Preview {
    SearchField(text: .constant(""))
        .padding()
        .background(Color.appBackground)
}
