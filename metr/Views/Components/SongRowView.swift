//
//  SongRowView.swift
//  metr
//

import SwiftUI

/// A song's title, artist, and BPM, with a caller-supplied leading badge —
/// an empty circle in the Library, a numbered circle in the Setlist.
struct SongRowView<Badge: View>: View {
    let song: Song
    @ViewBuilder var badge: () -> Badge

    var body: some View {
        HStack(spacing: 14) {
            badge()
                .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(song.title)
                    .font(.roboto(17, weight: .medium))
                    .foregroundStyle(Color.appTextPrimary)
                Text(song.artist)
                    .font(.roboto(14))
                    .foregroundStyle(Color.appTextSecondary)
            }

            Spacer()

            Text("\(song.bpm)")
                .font(.firaMono(20, weight: .medium))
                .foregroundStyle(Color.appTextPrimary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

#Preview {
    SongRowView(song: Song(title: "Song 1", artist: "Artist Name", bpm: 128)) {
        Circle().fill(Color.white.opacity(0.08))
    }
    .padding()
    .background(Color.appBackground)
}
