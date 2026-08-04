//
//  HomeView.swift
//  metr
//

import SwiftUI

/// The "Home" tab: switches between the portrait and landscape layouts
/// based on the available space. Hosted as a tab of the root `TabView`.
///
/// Live tempo values come from `TempoDetector`, which runs the on-device PLP
/// beat tracker against the microphone; the song name and target BPM are
/// sourced from the shared setlist.
struct HomeView: View {
    @Environment(SetlistStore.self) private var setlistStore
    @State private var tempo = TempoDetector()

    @State private var currentSongID: Song.ID?

    /// Falls back to the setlist's first song whenever nothing is explicitly
    /// selected yet, or the selected song was since removed — tracked by id
    /// rather than array position so a Setlist reorder can't silently swap
    /// out the song being displayed here.
    private var currentSong: Song? {
        if let currentSongID, let song = setlistStore.songs.first(where: { $0.id == currentSongID }) {
            return song
        }
        return setlistStore.songs.first
    }

    private var currentIndex: Int? {
        guard let currentSong else { return nil }
        return setlistStore.songs.firstIndex(where: { $0.id == currentSong.id })
    }

    private var songName: String {
        currentSong?.title ?? "No Song Selected"
    }

    private var targetBPM: Int {
        currentSong?.bpm ?? 120
    }

    private var canGoPrevious: Bool {
        guard let currentIndex else { return false }
        return currentIndex > 0
    }

    private var canGoNext: Bool {
        guard let currentIndex else { return false }
        return currentIndex < setlistStore.songs.count - 1
    }

    var body: some View {
        GeometryReader { proxy in
            if proxy.size.width > proxy.size.height {
                LandscapeHomeView(
                    currentBPM: tempo.currentBPM,
                    targetBPM: targetBPM,
                    high: tempo.highBPM,
                    average: tempo.averageBPM,
                    low: tempo.lowBPM
                )
            } else {
                PortraitHomeView(
                    currentBPM: tempo.currentBPM,
                    targetBPM: targetBPM,
                    trend: tempo.trend,
                    songName: songName,
                    history: tempo.history,
                    canGoPrevious: canGoPrevious,
                    canGoNext: canGoNext,
                    onPrevious: goToPrevious,
                    onNext: goToNext,
                    isListening: Binding(
                        get: { tempo.isListening },
                        set: { _ in tempo.toggleListening() }
                    )
                )
            }
        }
        .onChange(of: currentSong?.bpm, initial: true) { _, newValue in
            tempo.targetBPM = newValue
        }
        .alert(
            "Microphone Access Needed",
            isPresented: Binding(get: { tempo.permissionDenied }, set: { _ in })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Metr needs microphone access to detect tempo. Enable it in Settings.")
        }
    }

    private func goToPrevious() {
        guard let currentIndex, currentIndex > 0 else { return }
        currentSongID = setlistStore.songs[currentIndex - 1].id
    }

    private func goToNext() {
        guard let currentIndex, currentIndex < setlistStore.songs.count - 1 else { return }
        currentSongID = setlistStore.songs[currentIndex + 1].id
    }
}

#Preview {
    HomeView()
        .environment(SetlistStore())
}
