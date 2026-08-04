//
//  SetlistStore.swift
//  metr
//

import Foundation

/// The songs queued up for the current session, shared across the Setlist
/// tab and wherever songs get added to it via the environment.
@Observable
final class SetlistStore {
    var songs: [Song] = []
}
