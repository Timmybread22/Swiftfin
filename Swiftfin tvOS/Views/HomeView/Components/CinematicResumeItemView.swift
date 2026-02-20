//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import JellyfinAPI
import SwiftUI

extension HomeView {

    struct CinematicResumeView: View {

        @Router
        private var router

        @ObservedObject
        var viewModel: HomeViewModel

        private func itemSelectorImageSource(for item: BaseItemDto) -> ImageSource {
            if item.type == .episode {
                item.seriesImageSource(
                    .logo,
                    maxWidth: UIScreen.main.bounds.width * 0.4,
                    maxHeight: 200
                )
            } else {
                item.imageSource(
                    .logo,
                    maxWidth: UIScreen.main.bounds.width * 0.4,
                    maxHeight: 200
                )
            }
        }

        private func playTitle(for item: BaseItemDto) -> String {
            if (item.userData?.playbackPositionTicks ?? 0) > 0 {
                return item.progressLabel ?? L10n.continue
            }

            return L10n.play
        }

        @ViewBuilder
        private func metadata(for item: BaseItemDto) -> some View {
            DotHStack {
                if let firstGenre = item.genres?.first {
                    Text(firstGenre)
                }

                if let year = item.premiereDateYear {
                    Text(year)
                }

                if let runtime = item.runTimeLabel {
                    Text(runtime)
                }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.white.opacity(0.82))
            .lineLimit(1)
        }

        private func play(_ item: BaseItemDto) {
            let provider = item.getPlaybackItemProvider(userSession: viewModel.userSession)
            router.route(to: .videoPlayer(provider: provider))
        }

        var body: some View {
            CinematicItemSelector(items: viewModel.resumeItems.elements)
                .topContent { item in
                    VStack(alignment: .leading, spacing: 22) {
                        Text(L10n.continue)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .tracking(0.7)
                            .foregroundStyle(Color.white.opacity(0.72))

                        ImageView(itemSelectorImageSource(for: item))
                            .placeholder { _ in
                                Text(item.displayTitle)
                                    .font(.system(size: 56, weight: .heavy, design: .rounded))
                                    .lineLimit(2)
                                    .foregroundStyle(.white)
                            }
                            .failure {
                                Text(item.displayTitle)
                                    .font(.system(size: 56, weight: .heavy, design: .rounded))
                                    .lineLimit(2)
                                    .foregroundStyle(.white)
                            }
                            .aspectRatio(contentMode: .fit)
                            .frame(height: 110, alignment: .bottomLeading)

                        metadata(for: item)

                        if let overview = item.overview, overview.isNotEmpty {
                            Text(overview)
                                .font(.system(size: 20, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.90))
                                .lineLimit(3)
                                .frame(maxWidth: 900, alignment: .leading)
                        }

                        HStack(spacing: 16) {
                            Button {
                                play(item)
                            } label: {
                                Label(playTitle(for: item), systemImage: "play.fill")
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .padding(.horizontal, 26)
                                    .frame(height: 74)
                                    .background(
                                        Capsule()
                                            .fill(Color.white)
                                    )
                                    .foregroundStyle(.black)
                            }
                            .buttonStyle(.plain)

                            Button {
                                router.route(to: .item(item: item))
                            } label: {
                                Label(L10n.details, systemImage: "info.circle")
                                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                                    .padding(.horizontal, 26)
                                    .frame(height: 74)
                                    .background(
                                        Capsule()
                                            .fill(Color.white.opacity(0.12))
                                            .overlay {
                                                Capsule()
                                                    .stroke(Color.white.opacity(0.30), lineWidth: 1)
                                            }
                                    )
                                    .foregroundStyle(.white)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .edgePadding(.leading)
                    .frame(maxWidth: 980, alignment: .leading)
                    .padding(.top, 8)
                }
                .content { item in
                    // TODO: clean up
                    if item.type == .episode {
                        PosterButton<BaseItemDto>.EpisodeContentSubtitleContent.Subtitle(item: item)
                    } else {
                        Text(" ")
                    }
                }
                .onSelect { item in
                    router.route(to: .item(item: item))
                }
                .posterOverlay(for: BaseItemDto.self) { item in
                    LandscapePosterProgressBar(
                        title: item.progressLabel ?? L10n.continue,
                        progress: (item.userData?.playedPercentage ?? 0) / 100
                    )
                }
        }
    }
}
