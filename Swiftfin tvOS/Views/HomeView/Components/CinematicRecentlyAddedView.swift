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

    struct CinematicRecentlyAddedView: View {

        @Router
        private var router

        @ObservedObject
        var viewModel: RecentlyAddedLibraryViewModel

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

        var body: some View {
            CinematicItemSelector(items: viewModel.elements.elements)
                .topContent { item in
                    VStack(alignment: .leading, spacing: 20) {
                        Text(L10n.recentlyAdded.localizedCapitalized)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .tracking(0.7)
                            .foregroundStyle(Color.white.opacity(0.72))

                        ImageView(itemSelectorImageSource(for: item))
                            .placeholder { _ in
                                Text(item.displayTitle)
                                    .font(.system(size: 52, weight: .heavy, design: .rounded))
                                    .lineLimit(2)
                                    .foregroundStyle(.white)
                            }
                            .failure {
                                Text(item.displayTitle)
                                    .font(.system(size: 52, weight: .heavy, design: .rounded))
                                    .lineLimit(2)
                                    .foregroundStyle(.white)
                            }
                            .aspectRatio(contentMode: .fit)
                            .frame(height: 104, alignment: .bottomLeading)

                        metadata(for: item)

                        if let overview = item.overview, overview.isNotEmpty {
                            Text(overview)
                                .font(.system(size: 20, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.90))
                                .lineLimit(3)
                                .frame(maxWidth: 880, alignment: .leading)
                        }
                    }
                    .edgePadding(.leading)
                    .frame(maxWidth: 960, alignment: .leading)
                    .padding(.top, 8)
                }
                .onSelect { item in
                    router.route(to: .item(item: item))
                }
        }
    }
}
