//
//  ContentView.swift
//  metr
//
//  Created by Josh Lawson on 17/7/2026.
//

import SwiftUI

struct ContentView: View {
    @State private var setlistStore = SetlistStore()

    var body: some View {
        TabView {
            Tab(AppTab.home.title, systemImage: AppTab.home.systemImage) {
                HomeView()
            }
            Tab(AppTab.setlist.title, systemImage: AppTab.setlist.systemImage) {
                SetlistView()
            }
            Tab(AppTab.library.title, systemImage: AppTab.library.systemImage) {
                LibraryView()
            }
        }
        .tint(Color.appSecondary)
        .environment(setlistStore)
    }
}

#Preview {
    ContentView()
}
