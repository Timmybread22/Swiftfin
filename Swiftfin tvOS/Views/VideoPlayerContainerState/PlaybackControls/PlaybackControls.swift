//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import Defaults
import PreferencesView
import SwiftUI
import VLCUI

extension VideoPlayer {

    struct PlaybackControls: View {

        @Default(.VideoPlayer.jumpBackwardInterval)
        private var jumpBackwardInterval
        @Default(.VideoPlayer.jumpForwardInterval)
        private var jumpForwardInterval

        @EnvironmentObject
        private var containerState: VideoPlayerContainerState
        @EnvironmentObject
        private var focusGuide: FocusGuide
        @EnvironmentObject
        private var manager: MediaPlayerManager

        @OnPressEvent
        private var onPressEvent

        @Router
        private var router

        private var isPresentingOverlay: Bool {
            containerState.isPresentingOverlay
        }

        private var isPresentingSupplement: Bool {
            containerState.isPresentingSupplement
        }

        private var isScrubbing: Bool {
            containerState.isScrubbing
        }

        @ViewBuilder
        private var topContent: some View {
            if !isPresentingSupplement {
                NavigationBar()
                    .focusSection()
            }
        }

        @ViewBuilder
        private var bottomContent: some View {
            if !isPresentingSupplement {
                PlaybackProgress()
                    .focusGuide(focusGuide, tag: "playbackProgress")
            }
        }

        @ViewBuilder
        private var topBackground: some View {
            Color.black
                .maskLinearGradient {
                    (location: 0, opacity: 0.55)
                    (location: 1, opacity: 0)
                }
                .isVisible(isScrubbing || isPresentingOverlay)
                .animation(.linear(duration: 0.25), value: isPresentingOverlay)
        }

        @ViewBuilder
        private var bottomBackground: some View {
            Color.black
                .maskLinearGradient {
                    (location: 0, opacity: 0)
                    (location: 1, opacity: 0.60)
                }
                .isVisible(isScrubbing || isPresentingOverlay)
                .animation(.linear(duration: 0.25), value: isPresentingOverlay)
        }

        var body: some View {
            ZStack {
                VStack {
                    topContent
                        .edgePadding(.top)
                        .edgePadding(.horizontal)
                        .background(alignment: .top) {
                            topBackground
                        }

                    Spacer(minLength: 0)
                }

                VStack {
                    Spacer(minLength: 0)

                    bottomContent
                        .padding(.horizontal, 36)
                        .padding(.bottom, 24)
                        .background(alignment: .bottom) {
                            bottomBackground
                        }
                }
            }
            .animation(.linear(duration: 0.1), value: isScrubbing)
            .animation(.bouncy(duration: 0.4), value: isPresentingSupplement)
            .animation(.bouncy(duration: 0.25), value: isPresentingOverlay)
            .onReceive(onPressEvent) { press in
                switch press {
                case (.playPause, .began):
                    manager.togglePlayPause()
                case (.leftArrow, .began):
                    manager.proxy?.jumpBackward(jumpBackwardInterval.rawValue)
                case (.rightArrow, .began):
                    manager.proxy?.jumpForward(jumpForwardInterval.rawValue)
                case (.menu, .began):
                    if isPresentingSupplement {
                        containerState.selectedSupplement = nil
                    } else {
                        manager.proxy?.stop()
                        router.dismiss()
                    }
                default: ()
                }
            }
        }
    }
}
