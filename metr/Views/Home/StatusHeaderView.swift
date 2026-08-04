//
//  StatusHeaderView.swift
//  metr
//

import SwiftUI

/// Top status row: the app wordmark on the left, live/idle detection status
/// on the right.
struct StatusHeaderView: View {
    let isLive: Bool

    var body: some View {
        HStack {
            Text("Metr")
                .font(.firaMono(13))
                .tracking(2)
                .textCase(.uppercase)
                .foregroundStyle(Color.appTextSecondary)

            Spacer()

            HStack(spacing: 6) {
                if isLive {
                    Circle()
                        .fill(Color.appPrimary)
                        .frame(width: 6, height: 6)
                }
                Text(isLive ? "Live" : "Idle")
                    .font(.firaMono(13))
                    .tracking(2)
                    .textCase(.uppercase)
                    .foregroundStyle(Color.appTextSecondary)
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        StatusHeaderView(isLive: true)
        StatusHeaderView(isLive: false)
    }
    .padding()
    .background(Color.appBackground)
}
