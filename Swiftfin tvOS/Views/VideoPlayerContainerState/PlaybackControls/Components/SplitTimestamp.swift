//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import SwiftUI

extension VideoPlayer.PlaybackControls {

    struct SplitTimeStamp: View {

        @EnvironmentObject
        private var manager: MediaPlayerManager
        @EnvironmentObject
        private var scrubbedSecondsBox: PublishedBox<Duration>

        private var scrubbedSeconds: Duration {
            scrubbedSecondsBox.value
        }

        var body: some View {
            HStack {
                Text(scrubbedSeconds, format: .runtime)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let runtime = manager.item.runtime {
                    Text(.zero - (runtime - scrubbedSeconds), format: .runtime)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                } else {
                    Text(verbatim: .emptyRuntime)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .font(.footnote)
            .foregroundStyle(.white.opacity(0.85))
            .monospacedDigit()
        }
    }
}
