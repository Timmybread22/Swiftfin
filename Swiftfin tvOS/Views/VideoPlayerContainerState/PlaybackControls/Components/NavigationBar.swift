//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import SwiftUI

extension VideoPlayer.PlaybackControls {

    struct NavigationBar: View {

        @EnvironmentObject
        private var manager: MediaPlayerManager

        var body: some View {
            HStack(alignment: .top, spacing: 20) {
                if let subtitle = manager.item.subtitle {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(subtitle)
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.75))

                        Text(manager.item.displayTitle)
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(manager.item.displayTitle)
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                ActionButtons()
            }
        }
    }
}
