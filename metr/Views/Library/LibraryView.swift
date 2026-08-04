//
//  LibraryView.swift
//  metr
//

import SwiftUI

/// The "Library" tab: search getsongbpm.com for a song's tempo. Doubles as
/// the "Add from Library" picker when presented as a sheet with
/// `onSelectSong` set — tapping a result then adds it to the setlist
/// instead of doing nothing.
struct LibraryView: View {
    @Environment(\.dismiss) private var dismiss

    var onSelectSong: ((Song) -> Void)? = nil

    @State private var searchText = ""
    @State private var state: SearchState = .idle
    @State private var searchTask: Task<Void, Never>?

    private enum SearchState {
        case idle
        case searching
        case empty
        case results([Song])
        case failed
    }

    var body: some View {
        ZStack {
            AmbientBackground()

            VStack(spacing: 20) {
                header
                SearchField(text: $searchText)
                content
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: searchText) { _, newValue in scheduleSearch(for: newValue) }
        .onDisappear { searchTask?.cancel() }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .idle:
            Spacer()
            EmptyStateView(title: "Search the Catalog", subtitle: "Find a song to see its tempo")
            Spacer()
        case .searching:
            Spacer()
            ProgressView()
                .tint(Color.appTextSecondary)
            Spacer()
        case .empty:
            Spacer()
            EmptyStateView(title: "No Results", subtitle: "Try a different search")
            Spacer()
        case .failed:
            Spacer()
            EmptyStateView(title: "Couldn't Load Songs", subtitle: "Check your connection and try again")
            Spacer()
        case .results(let songs):
            ScrollView {
                CardList(data: songs) { _, song in row(for: song) }
            }
        }

        attribution
    }

    @ViewBuilder
    private func row(for song: Song) -> some View {
        if let onSelectSong {
            Button {
                onSelectSong(song)
            } label: {
                SongRowView(song: song) {
                    Circle().fill(Color.white.opacity(0.08))
                }
            }
            .buttonStyle(.plain)
        } else {
            SongRowView(song: song) {
                Circle().fill(Color.white.opacity(0.08))
            }
        }
    }

    private var attribution: some View {
        Text("Tempo data from GetSongBPM.com")
            .font(.firaMono(10))
            .tracking(1)
            .foregroundStyle(Color.appTextSecondary.opacity(0.6))
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
            }

            Text("Library")
                .font(.roboto(30, weight: .bold))
                .foregroundStyle(Color.appTextPrimary)

            Spacer()
        }
    }

    private func scheduleSearch(for query: String) {
        searchTask?.cancel()

        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            state = .idle
            return
        }

        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }

            state = .searching
            do {
                let songs = try await GetSongBPMService.search(for: query)
                guard !Task.isCancelled else { return }
                state = songs.isEmpty ? .empty : .results(songs)
            } catch {
                guard !Task.isCancelled else { return }
                state = .failed
            }
        }
    }
}

#Preview {
    LibraryView()
}
