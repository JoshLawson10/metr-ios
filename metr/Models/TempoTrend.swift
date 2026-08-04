//
//  TempoTrend.swift
//  metr
//

import Foundation

/// Describes how the detected tempo is currently moving relative to the target BPM.
enum TempoTrend {
    case speedingUp
    case slowingDown
    case steady

    var label: String {
        switch self {
        case .speedingUp: "Speeding Up"
        case .slowingDown: "Slowing Down"
        case .steady: "Steady"
        }
    }

    var systemImage: String {
        switch self {
        case .speedingUp: "arrow.up"
        case .slowingDown: "arrow.down"
        case .steady: "arrow.right"
        }
    }
}
