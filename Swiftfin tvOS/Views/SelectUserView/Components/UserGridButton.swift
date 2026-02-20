//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import Defaults
import JellyfinAPI
import SwiftUI

extension SelectUserView {

    struct UserGridButton: View {

        @Default(.accentColor)
        private var accentColor

        @Environment(\.isEditing)
        private var isEditing
        @Environment(\.isSelected)
        private var isSelected
        @FocusState
        private var isFocused: Bool

        private let user: UserState
        private let server: ServerState
        private let showServer: Bool
        private let action: () -> Void
        private let onDelete: () -> Void

        // MARK: - Initializer

        init(
            user: UserState,
            server: ServerState,
            showServer: Bool,
            action: @escaping () -> Void,
            onDelete: @escaping () -> Void
        ) {
            self.user = user
            self.server = server
            self.showServer = showServer
            self.action = action
            self.onDelete = onDelete
        }

        // MARK: - Label Foreground Style

        private var labelForegroundStyle: some ShapeStyle {
            guard isEditing else { return .primary }

            return isSelected ? .primary : .secondary
        }

        // MARK: - Body

        var body: some View {
            Button(action: action) {
                VStack(spacing: 18) {
                    UserProfileImage(
                        userID: user.id,
                        source: user.profileImageSource(
                            client: server.client
                        ),
                        pipeline: .Swiftfin.local
                    )
                    .frame(width: 150, height: 150)
                    .clipShape(Circle())
                    .overlay(alignment: .bottomTrailing) {
                        if isEditing && isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 52, height: 52)
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(accentColor.overlayColor, accentColor)
                                .offset(x: 6, y: 6)
                        }
                    }
                    .shadow(color: .black.opacity(0.35), radius: 14, x: 0, y: 8)

                    VStack(spacing: 6) {
                        Text(user.username)
                            .font(.system(size: 48, weight: .semibold))
                            .foregroundStyle(labelForegroundStyle)
                            .lineLimit(1)

                        if showServer {
                            Text(server.name)
                                .font(.title3)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
                .frame(width: 300, height: 370)
                .background {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.white.opacity(isFocused ? 0.12 : 0.08))
                        .overlay {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(Color.white.opacity(isFocused ? 0.32 : 0.12), lineWidth: isFocused ? 3 : 1)
                        }
                }
                .scaleEffect(isFocused ? 1.03 : 1.0)
                .animation(.easeOut(duration: 0.14), value: isFocused)
                .hoverEffect(.highlight)
                .focused($isFocused)
                .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .buttonStyle(.plain)
            .contextMenu {
                if !isEditing {
                    Button(
                        L10n.delete,
                        role: .destructive,
                        action: onDelete
                    )
                }
            }
        }
    }
}
