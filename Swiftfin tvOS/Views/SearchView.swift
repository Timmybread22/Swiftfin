//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import Defaults
import Foundation
import JellyfinAPI
import SwiftUI

struct SearchView: View {

    @Default(.Customization.searchPosterType)
    private var searchPosterType
    @Default(.jellyseerrBaseURL)
    private var jellyseerrBaseURL
    @Default(.jellyseerrAPIKey)
    private var jellyseerrAPIKey

    @Router
    private var router

    @State
    private var searchQuery = ""
    @State
    private var jellyseerrResults: [JellyseerrSearchClient.SearchResult] = []
    @State
    private var jellyseerrSearchError: String?
    @State
    private var jellyseerrIsSearching = false
    @State
    private var jellyseerrRequestingID: String?
    @State
    private var requestedResultIDs: Set<String> = []
    @State
    private var jellyseerrTask: Task<Void, Never>?
    @State
    private var selectedMetadataResult: JellyseerrSearchClient.SearchResult?
    @FocusState
    private var focusedJellyseerrResultID: String?

    @StateObject
    private var viewModel = SearchViewModel()

    // Temporary hard override for local testing.
    private let forcedJellyseerrBaseURL = "http://192.168.1.106:5055"
    private let forcedJellyseerrAPIKey = "MTc3MDg3MTY4NDEyNGE0NjI5MDc2LWM3NGItNGNjZC1hNzc0LTk0ZjA5Njc5MDFiOQ=="

    private var isJellyseerrConfigured: Bool {
        forcedJellyseerrBaseURL.isNotEmpty && forcedJellyseerrAPIKey.isNotEmpty
    }

    private func resultID(_ result: JellyseerrSearchClient.SearchResult) -> String {
        "\(result.mediaType)-\(result.id)"
    }

    @ViewBuilder
    private var suggestionsView: some View {
        VStack(spacing: 20) {
            ForEach(viewModel.suggestions) { item in
                Button(item.displayTitle) {
                    searchQuery = item.displayTitle
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var resultsView: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                if let movies = viewModel.items[.movie], movies.isNotEmpty {
                    itemsSection(
                        title: L10n.movies,
                        type: .movie,
                        items: movies,
                        posterType: searchPosterType
                    )
                }

                if let series = viewModel.items[.series], series.isNotEmpty {
                    itemsSection(
                        title: L10n.tvShows,
                        type: .series,
                        items: series,
                        posterType: searchPosterType
                    )
                }

                if let collections = viewModel.items[.boxSet], collections.isNotEmpty {
                    itemsSection(
                        title: L10n.collections,
                        type: .boxSet,
                        items: collections,
                        posterType: searchPosterType
                    )
                }

                if let episodes = viewModel.items[.episode], episodes.isNotEmpty {
                    itemsSection(
                        title: L10n.episodes,
                        type: .episode,
                        items: episodes,
                        posterType: searchPosterType
                    )
                }

                if let musicVideos = viewModel.items[.musicVideo], musicVideos.isNotEmpty {
                    itemsSection(
                        title: L10n.musicVideos,
                        type: .musicVideo,
                        items: musicVideos,
                        posterType: .landscape
                    )
                }

                if let videos = viewModel.items[.video], videos.isNotEmpty {
                    itemsSection(
                        title: L10n.videos,
                        type: .video,
                        items: videos,
                        posterType: .landscape
                    )
                }

                if let programs = viewModel.items[.program], programs.isNotEmpty {
                    itemsSection(
                        title: L10n.programs,
                        type: .program,
                        items: programs,
                        posterType: .landscape
                    )
                }

                if let channels = viewModel.items[.tvChannel], channels.isNotEmpty {
                    itemsSection(
                        title: L10n.channels,
                        type: .tvChannel,
                        items: channels,
                        posterType: .square
                    )
                }

                if let musicArtists = viewModel.items[.musicArtist], musicArtists.isNotEmpty {
                    itemsSection(
                        title: L10n.artists,
                        type: .musicArtist,
                        items: musicArtists,
                        posterType: .portrait
                    )
                }

                if let people = viewModel.items[.person], people.isNotEmpty {
                    itemsSection(
                        title: L10n.people,
                        type: .person,
                        items: people,
                        posterType: .portrait
                    )
                }
            }
            .edgePadding(.vertical)
        }
    }

    @ViewBuilder
    private var jellyseerrFallbackView: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                Text("Search Jellyseerr")
                    .font(.system(size: 40, weight: .bold, design: .rounded))

                if !isJellyseerrConfigured {
                    Text("Set Jellyseerr URL and API key in Settings.")
                        .foregroundStyle(.secondary)
                    Button("Search in Jellyseerr") {
                        searchInJellyseerr(query: searchQuery)
                    }
                    .buttonStyle(.tintedMaterial(tint: .orange, foregroundColor: .primary))
                } else if jellyseerrIsSearching {
                    ProgressView()
                    Button("Retry") {
                        searchInJellyseerr(query: searchQuery)
                    }
                    .buttonStyle(.tintedMaterial(tint: .orange, foregroundColor: .primary))
                } else if let jellyseerrSearchError {
                    Text(jellyseerrSearchError)
                        .foregroundStyle(.red)
                    Button("Retry") {
                        searchInJellyseerr(query: searchQuery)
                    }
                    .buttonStyle(.tintedMaterial(tint: .orange, foregroundColor: .primary))
                } else if jellyseerrResults.isEmpty {
                    Text("No Jellyseerr matches.")
                        .foregroundStyle(.secondary)
                    Button("Search in Jellyseerr") {
                        searchInJellyseerr(query: searchQuery)
                    }
                    .buttonStyle(.tintedMaterial(tint: .orange, foregroundColor: .primary))
                } else {
                    if let selectedMetadataResult {
                        jellyseerrMetadataCard(for: selectedMetadataResult)
                    }

                    LazyVStack(spacing: 14) {
                        ForEach(jellyseerrResults) { result in
                            HStack(spacing: 18) {
                                Button {
                                    selectedMetadataResult = result
                                } label: {
                                    HStack(spacing: 18) {
                                        AsyncImage(url: result.posterURL) { image in
                                            image
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                        } placeholder: {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .fill(Color.white.opacity(0.08))
                                                Image(systemName: result.mediaType == "movie" ? "film" : "tv")
                                                    .font(.title2.weight(.semibold))
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        .frame(width: 120, height: 120)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                        VStack(alignment: .leading, spacing: 6) {
                                            Text(result.displayTitle)
                                                .lineLimit(1)
                                                .font(.system(size: 34, weight: .bold, design: .rounded))
                                            Text(result.mediaType == "movie" ? L10n.movies : L10n.tvShows)
                                                .font(.title3.weight(.medium))
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                }
                                .buttonStyle(.plain)

                                Text(statusTitle(for: result))
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Color.black.opacity(0.35), in: Capsule())

                                Button(requestButtonTitle(for: result)) {
                                    requestInJellyseerr(result)
                                }
                                .buttonStyle(.tintedMaterial(tint: .orange, foregroundColor: .primary))
                                .enabled(canRequest(result) && jellyseerrRequestingID != resultID(result))
                                .focused($focusedJellyseerrResultID, equals: resultID(result))
                                .frame(width: 170)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color.white.opacity(0.06))
                            )
                        }
                    }
                }
            }
            .safeAreaPadding(.top, 120)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .focusSection()
    }

    @ViewBuilder
    private func jellyseerrMetadataCard(for result: JellyseerrSearchClient.SearchResult) -> some View {
        HStack(alignment: .top, spacing: 22) {
            AsyncImage(url: result.posterURL) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                    Image(systemName: result.mediaType == "movie" ? "film" : "tv")
                        .font(.title.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 188, height: 282)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
            }

            VStack(alignment: .leading, spacing: 12) {
                Text(result.displayTitle)
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .lineLimit(2)

                HStack(spacing: 10) {
                    Text(result.mediaType == "movie" ? L10n.movies : L10n.tvShows)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.08), in: Capsule())
                    Text(statusTitle(for: result))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.32), in: Capsule())
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

                if let overview = result.overview, overview.isNotEmpty {
                    Text(overview)
                        .font(.title3.weight(.regular))
                        .lineLimit(4)
                        .foregroundStyle(.white.opacity(0.86))
                }

                HStack(spacing: 14) {
                    Button(requestButtonTitle(for: result)) {
                        requestInJellyseerr(result)
                    }
                    .buttonStyle(.tintedMaterial(tint: .orange, foregroundColor: .primary))
                    .enabled(canRequest(result) && jellyseerrRequestingID != resultID(result))
                    .frame(width: 210, height: 76)

                    Button("Close") {
                        selectedMetadataResult = nil
                    }
                    .buttonStyle(.material)
                    .frame(width: 170, height: 76)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.09),
                            Color.white.opacity(0.04),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                }
        )
    }

    private func statusTitle(for result: JellyseerrSearchClient.SearchResult) -> String {
        switch result.mediaInfo?.status {
        case 5: "Available"
        case 2, 3, 4: "Requested"
        case 6: "Deleted"
        default: "Not Requested"
        }
    }

    private func canRequest(_ result: JellyseerrSearchClient.SearchResult) -> Bool {
        if requestedResultIDs.contains(resultID(result)) {
            return false
        }

        switch result.mediaInfo?.status {
        case 5, 2, 3, 4:
            return false
        default:
            return true
        }
    }

    private func requestButtonTitle(for result: JellyseerrSearchClient.SearchResult) -> String {
        if jellyseerrRequestingID == resultID(result) {
            return "Requesting"
        }
        if requestedResultIDs.contains(resultID(result)) || !canRequest(result) {
            return "Requested"
        }
        return "Request"
    }

    private func searchInJellyseerr(query: String) {
        jellyseerrTask?.cancel()

        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isJellyseerrConfigured, normalizedQuery.isNotEmpty else {
            jellyseerrResults = []
            jellyseerrSearchError = nil
            jellyseerrIsSearching = false
            return
        }

        jellyseerrIsSearching = true
        jellyseerrSearchError = nil

        jellyseerrTask = Task {
            do {
                let client = try JellyseerrSearchClient(
                    baseURLString: forcedJellyseerrBaseURL,
                    apiKey: forcedJellyseerrAPIKey
                )
                let results = try await client.search(query: normalizedQuery)

                guard !Task.isCancelled else { return }

                await MainActor.run {
                    jellyseerrResults = results
                    jellyseerrIsSearching = false
                    focusedJellyseerrResultID = results.first.map(resultID)
                }
            } catch {
                guard !Task.isCancelled else { return }

                await MainActor.run {
                    jellyseerrResults = []
                    jellyseerrIsSearching = false
                    jellyseerrSearchError = error.localizedDescription
                }
            }
        }
    }

    private func requestInJellyseerr(_ result: JellyseerrSearchClient.SearchResult) {
        guard canRequest(result) else { return }
        jellyseerrRequestingID = resultID(result)

        Task {
            do {
                let client = try JellyseerrSearchClient(
                    baseURLString: forcedJellyseerrBaseURL,
                    apiKey: forcedJellyseerrAPIKey
                )
                try await client.request(result: result)

                await MainActor.run {
                    requestedResultIDs.insert(resultID(result))
                    jellyseerrRequestingID = nil
                }
            } catch {
                await MainActor.run {
                    jellyseerrSearchError = error.localizedDescription
                    jellyseerrRequestingID = nil
                }
            }
        }
    }

    private func select(_ item: BaseItemDto) {
        switch item.type {
        case .program, .tvChannel:
            let provider = item.getPlaybackItemProvider(userSession: viewModel.userSession)
            router.route(to: .videoPlayer(provider: provider))
        default:
            router.route(to: .item(item: item))
        }
    }

    @ViewBuilder
    private func itemsSection(
        title: String,
        type: BaseItemKind,
        items: [BaseItemDto],
        posterType: PosterDisplayType
    ) -> some View {
        PosterHStack(
            title: title,
            type: posterType,
            items: items,
            action: select
        )
    }

    var body: some View {
        ZStack {
            switch viewModel.state {
            case .error:
                viewModel.error.map {
                    ErrorView(error: $0)
                }
            case .initial:
                if viewModel.hasNoResults {
                    if viewModel.canSearch {
                        jellyseerrFallbackView
                    } else {
                        suggestionsView
                    }
                } else {
                    resultsView
                }
            case .searching:
                ProgressView()
            }
        }
        .focusSection()
        .animation(.linear(duration: 0.1), value: viewModel.state)
        .ignoresSafeArea(edges: [.bottom, .horizontal])
        .refreshable {
            viewModel.search(query: searchQuery)
        }
        .onFirstAppear {
            viewModel.getSuggestions()
        }
        .onChange(of: searchQuery) { _, newValue in
            viewModel.search(query: newValue)
            searchInJellyseerr(query: newValue)
        }
        .onDisappear {
            jellyseerrTask?.cancel()
        }
        .searchable(text: $searchQuery, prompt: L10n.search)
    }
}

private struct JellyseerrSearchClient {

    struct SearchResult: Decodable, Identifiable {
        struct MediaInfo: Decodable {
            let status: Int?
        }

        let id: Int
        let mediaType: String
        let title: String?
        let name: String?
        let posterPath: String?
        let overview: String?
        let releaseDate: String?
        let firstAirDate: String?
        let mediaInfo: MediaInfo?

        var displayTitle: String {
            let base = title ?? name ?? "Unknown"
            let date = releaseDate ?? firstAirDate
            guard let date, date.count >= 4 else { return base }
            return "\(base) (\(date.prefix(4)))"
        }

        var posterURL: URL? {
            guard let posterPath, posterPath.isNotEmpty else { return nil }
            return URL(string: "https://image.tmdb.org/t/p/w342\(posterPath)")
        }
    }

    private struct SearchResponse: Decodable {
        let results: [SearchResult]
    }

    private struct RequestPayload: Encodable {
        let mediaType: String
        let mediaId: Int
    }

    private let baseURL: URL
    private let apiKey: String

    init(baseURLString: String, apiKey: String) throws {
        let base = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)

        guard base.isNotEmpty, key.isNotEmpty else {
            throw ErrorMessage("Jellyseerr is not configured.")
        }

        let fullBase = base.contains("://") ? base : "http://\(base)"
        guard let parsed = URL(string: fullBase) else {
            throw ErrorMessage("Jellyseerr URL is invalid.")
        }

        var components = URLComponents(url: parsed, resolvingAgainstBaseURL: false)
        var path = (components?.path ?? "").trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if path.hasSuffix("api/v1") {
            path.removeLast("api/v1".count)
            path = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        }
        components?.path = path.isEmpty ? "" : "/\(path)"

        guard let normalized = components?.url else {
            throw ErrorMessage("Jellyseerr URL is invalid.")
        }

        self.baseURL = normalized
        self.apiKey = key
    }

    func search(query: String) async throws -> [SearchResult] {
        var request = try makeRequest(path: "/search", method: "GET")
        var components = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!
        components.queryItems = [
            .init(name: "query", value: query),
            .init(name: "page", value: "1"),
        ]
        request.url = components.url
        request.setValue(apiKey, forHTTPHeaderField: "X-Api-Key")

        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response: response, data: data)

        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)
        return decoded.results.filter { $0.mediaType == "movie" || $0.mediaType == "tv" }
    }

    func request(result: SearchResult) async throws {
        var request = try makeRequest(path: "/request", method: "POST")
        request.setValue(apiKey, forHTTPHeaderField: "X-Api-Key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            RequestPayload(mediaType: result.mediaType, mediaId: result.id)
        )

        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response: response, data: data)
    }

    private func makeRequest(path: String, method: String) throws -> URLRequest {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw ErrorMessage("Unable to build Jellyseerr request.")
        }

        let basePath = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let endpoint = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        components.path = "/" + [basePath, "api/v1", endpoint].filter(\.isNotEmpty).joined(separator: "/")

        guard let url = components.url else {
            throw ErrorMessage("Unable to build Jellyseerr request.")
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    private func validate(response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ErrorMessage("Invalid Jellyseerr response.")
        }

        guard (200 ... 299).contains(httpResponse.statusCode) else {
            let message = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let message, message.isNotEmpty {
                throw ErrorMessage("Jellyseerr error (\(httpResponse.statusCode)): \(message)")
            } else {
                throw ErrorMessage("Jellyseerr error (\(httpResponse.statusCode)).")
            }
        }
    }
}
