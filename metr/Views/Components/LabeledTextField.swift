//
//  LabeledTextField.swift
//  metr
//

import SwiftUI

/// A pill-shaped text field with a small tracked caption above it — used
/// throughout the "Add a new song" form.
struct LabeledTextField: View {
    let label: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    var suffix: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.firaMono(11))
                .tracking(1.5)
                .textCase(.uppercase)
                .foregroundStyle(Color.appTextSecondary)

            HStack(spacing: 4) {
                TextField("", text: $text)
                    .keyboardType(keyboardType)
                if let suffix {
                    Text(suffix)
                }
            }
            .font(.roboto(18))
            .foregroundStyle(Color.appTextPrimary)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Capsule().fill(Color.white.opacity(0.04)))
        .overlay(Capsule().stroke(Color.white.opacity(0.08), lineWidth: 1))
    }
}

#Preview {
    VStack(spacing: 16) {
        LabeledTextField(label: "Song Name", text: .constant("Song 1"))
        LabeledTextField(label: "Tempo", text: .constant("120"), keyboardType: .numberPad, suffix: "BPM")
    }
    .padding()
    .background(Color.appBackground)
}
