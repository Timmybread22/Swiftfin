//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import OrderedCollections
import SwiftUI

extension SelectUserView {

    struct AddUserGridButton: View {

        @Environment(\.isEnabled)
        private var isEnabled
        @FocusState
        private var isFocused: Bool

        let selectedServer: ServerState?
        let servers: OrderedSet<ServerState>
        let action: (ServerState) -> Void

        @ViewBuilder
        private var label: some View {
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.10))

                    RelativeSystemImageView(systemName: "plus")
                        .foregroundStyle(.white.opacity(0.8))
                }
                .frame(width: 150, height: 150)
                .shadow(color: .black.opacity(0.35), radius: 14, x: 0, y: 8)

                Text(L10n.addUser)
                    .font(.system(size: 48, weight: .semibold))
                    .foregroundStyle(isEnabled ? .white : .secondary)

                if selectedServer == nil {
                    Text(" ")
                        .font(.title3)
                        .hidden()
                }
            }
            .frame(width: 300, height: 370)
            .background {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.white.opacity(isFocused ? 0.10 : 0.06))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color.white.opacity(isFocused ? 0.30 : 0.10), lineWidth: isFocused ? 3 : 1)
                    }
            }
            .scaleEffect(isFocused ? 1.03 : 1.0)
            .animation(.easeOut(duration: 0.14), value: isFocused)
            .focused($isFocused)
            .hoverEffect(.highlight)
        }

        var body: some View {
            ConditionalMenu(
                tracking: selectedServer,
                action: action
            ) {
                Text(L10n.selectServer)

                ForEach(servers) { server in
                    Button {
                        action(server)
                    } label: {
                        Text(server.name)
                        Text(server.currentURL.absoluteString)
                    }
                }
            } label: {
                label
            }
            .buttonStyle(.plain)
        }
    }
}
