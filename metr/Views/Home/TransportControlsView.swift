//
//  TransportControlsView.swift
//  metr
//

import SwiftUI

/// Current song name plus previous / play-pause / next transport controls.
struct TransportControlsView: View {
    let songName: String
    let isPlaying: Bool
    let canGoPrevious: Bool
    let canGoNext: Bool
    let onPrevious: () -> Void
    let onPlayPause: () -> Void
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Text(songName)
                .font(.roboto(21))
                .foregroundStyle(Color.appTextPrimary)

            HStack(spacing: 28) {
                TransportButton(systemImage: "chevron.left", style: .secondary, action: onPrevious)
                    .disabled(!canGoPrevious)
                TransportButton(systemImage: isPlaying ? "pause.fill" : "play.fill", style: .primary, action: onPlayPause)
                TransportButton(systemImage: "chevron.right", style: .secondary, action: onNext)
                    .disabled(!canGoNext)
            }
        }
    }
}

#Preview {
    TransportControlsView(
        songName: "Song Name",
        isPlaying: false,
        canGoPrevious: true,
        canGoNext: true,
        onPrevious: {},
        onPlayPause: {},
        onNext: {}
    )
    .padding()
    .background(Color.appBackground)
}
