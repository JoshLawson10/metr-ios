//
//  AmbientBackground.swift
//  metr
//

import SwiftUI

/// Full-bleed background: base color plus a soft radial glow behind the
/// upper content, matching the ambient stage-lighting look of the design.
struct AmbientBackground: View {
    var body: some View {
        ZStack {
            Color.appBackground

            RadialGradient(
                colors: [Color.appPrimary.opacity(0.35), Color.appPrimary.opacity(0)],
                center: UnitPoint(x: 0.5, y: 0.34),
                startRadius: 0,
                endRadius: 280
            )
        }
        .ignoresSafeArea()
    }
}

#Preview {
    AmbientBackground()
}
