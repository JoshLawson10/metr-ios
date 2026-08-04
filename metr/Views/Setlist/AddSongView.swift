//
//  AddSongView.swift
//  metr
//

import SwiftUI

/// The "Add a new song" form, pushed from ``SetlistView``.
struct AddSongView: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (Song) -> Void

    @State private var title = ""
    @State private var artist = ""
    @State private var tempo = "120"

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty && Int(tempo) != nil
    }

    var body: some View {
        ZStack {
            AmbientBackground()

            VStack(spacing: 20) {
                header

                LabeledTextField(label: "Song Name", text: $title)
                LabeledTextField(label: "Artist Name", text: $artist)
                LabeledTextField(label: "Tempo", text: $tempo, keyboardType: .numberPad, suffix: "BPM")

                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        // A ZStack keeps the title dead-centered regardless of the leading
        // and trailing buttons' differing widths.
        ZStack {
            Text("Add a new song")
                .font(.roboto(17))
                .foregroundStyle(Color.appTextPrimary)

            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color.appTextPrimary)
                }

                Spacer()

                Button {
                    onSave(Song(title: title, artist: artist, bpm: Int(tempo) ?? 120))
                    dismiss()
                } label: {
                    CircularIconView(systemImage: "checkmark", size: 36)
                }
                .disabled(!canSave)
                .opacity(canSave ? 1 : 0.4)
            }
        }
    }
}

#Preview {
    NavigationStack {
        AddSongView { _ in }
    }
}
