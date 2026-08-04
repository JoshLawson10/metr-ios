//
//  SetlistView.swift
//  metr
//

import SwiftUI

/// The "Setlist" tab: the songs queued for the current session, with a "+"
/// menu to add a custom song or pull one in from the Library.
struct SetlistView: View {
    @Environment(SetlistStore.self) private var setlistStore

    @State private var showingAddSong = false
    @State private var showingLibraryPicker = false

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientBackground()

                VStack(spacing: 20) {
                    header

                    if setlistStore.songs.isEmpty {
                        Spacer()
                        EmptyStateView(title: "No Songs", subtitle: "Tap the + to add a new song")
                        Spacer()
                    } else {
                        // List has no intrinsic content size, so it always
                        // fills whatever frame it's given. Rows are a fixed
                        // height, so cap the frame at the content's actual
                        // height (up to whatever space is available) to keep
                        // the card compact instead of stretching full-length.
                        GeometryReader { proxy in
                            setlistList
                                .frame(height: min(listContentHeight, proxy.size.height))
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showingAddSong) {
                AddSongView { song in
                    setlistStore.songs.append(song)
                }
            }
            .sheet(isPresented: $showingLibraryPicker) {
                LibraryView { song in
                    // A fresh id: the same catalog song can be queued more
                    // than once, and each occurrence needs its own identity
                    // for the list to reorder/delete it independently.
                    setlistStore.songs.append(Song(title: song.title, artist: song.artist, bpm: song.bpm))
                    showingLibraryPicker = false
                }
            }
        }
    }

    /// `SongRowView`'s fixed rendered height (44pt badge + 10pt top/bottom
    /// padding), plus a hairline for the row separator.
    private static let rowHeight: CGFloat = 65

    private var listContentHeight: CGFloat {
        CGFloat(setlistStore.songs.count) * Self.rowHeight
    }

    /// A native `List` so songs get real drag-to-reorder and swipe-to-delete,
    /// re-skinned to match the app's card styling.
    private var setlistList: some View {
        List {
            ForEach(setlistStore.songs) { song in
                let position = index(of: song)
                SongRowView(song: song) { badge(number: position + 1) }
                    .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
                    .listRowBackground(Color.clear)
                    .listRowSeparatorTint(Color.white.opacity(0.08))
                    .listRowSeparator(position == setlistStore.songs.count - 1 ? .hidden : .visible)
            }
            .onMove { setlistStore.songs.move(fromOffsets: $0, toOffset: $1) }
            .onDelete { setlistStore.songs.remove(atOffsets: $0) }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .cardBackground()
    }

    private func index(of song: Song) -> Int {
        setlistStore.songs.firstIndex(where: { $0.id == song.id }) ?? 0
    }

    private func badge(number: Int) -> some View {
        ZStack {
            Circle().fill(Color.white.opacity(0.08))
            Text("\(number)")
                .font(.firaMono(15, weight: .medium))
                .foregroundStyle(Color.appTextPrimary)
        }
    }

    private var header: some View {
        HStack {
            Text("Setlist")
                .font(.roboto(30, weight: .bold))
                .foregroundStyle(Color.appTextPrimary)

            Spacer()

            Menu {
                Button("Add Custom Song") { showingAddSong = true }
                Button("Add from Library") { showingLibraryPicker = true }
            } label: {
                CircularIconView(systemImage: "plus")
            }
        }
    }
}

#Preview {
    SetlistView()
        .environment(SetlistStore())
}
