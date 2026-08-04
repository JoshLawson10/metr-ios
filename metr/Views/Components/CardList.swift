//
//  CardList.swift
//  metr
//

import SwiftUI

/// A `cardBackground`-wrapped, divider-separated list — the shared
/// container behind the Setlist and Library song lists.
struct CardList<Data: RandomAccessCollection, RowContent: View>: View where Data.Element: Identifiable {
    let data: Data
    @ViewBuilder var rowContent: (Int, Data.Element) -> RowContent

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(data.enumerated()), id: \.element.id) { index, element in
                if index > 0 {
                    Divider().overlay(Color.white.opacity(0.08))
                }
                rowContent(index, element)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .cardBackground()
    }
}

#Preview {
    CardList(data: [
        Song(title: "Song 1", artist: "Artist Name", bpm: 128),
        Song(title: "Song 2", artist: "Artist Name", bpm: 120),
    ]) { _, song in
        SongRowView(song: song) { Circle().fill(Color.white.opacity(0.08)) }
    }
    .padding()
    .background(Color.appBackground)
}
