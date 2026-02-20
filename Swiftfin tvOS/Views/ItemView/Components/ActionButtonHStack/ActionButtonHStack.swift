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

extension ItemView {

    struct ActionButtonHStack: View {

        @StoredValue(.User.enabledTrailers)
        private var enabledTrailers: TrailerSelection

        @Default(.jellyseerrBaseURL)
        private var jellyseerrBaseURL
        @Default(.jellyseerrAPIKey)
        private var jellyseerrAPIKey

        // MARK: - Observed, State, & Environment Objects

        @Router
        private var router

        @ObservedObject
        var viewModel: ItemViewModel

        @StateObject
        private var deleteViewModel: DeleteItemViewModel
        @StateObject
        private var metadataViewModel: RefreshMetadataViewModel

        // MARK: - Dialog States

        @State
        private var showConfirmationDialog = false
        @State
        private var isPresentingEventAlert = false
        @State
        private var isRequestingInJellyseerr = false
        @State
        private var requestedInJellyseerr = false

        // MARK: - Error State

        @State
        private var error: Error?

        // Temporary hard override for local testing.
        private let forcedJellyseerrBaseURL = "http://192.168.1.106:5055"
        private let forcedJellyseerrAPIKey = "MTc3MDg3MTY4NDEyNGE0NjI5MDc2LWM3NGItNGNjZC1hNzc0LTk0ZjA5Njc5MDFiOQ=="

        // MARK: - Can Delete Item

        private var canDelete: Bool {
            viewModel.userSession?.user.permissions.items.canDelete(item: viewModel.item) == true
        }

        // MARK: - Can Refresh Item

        private var canRefresh: Bool {
            viewModel.userSession?.user.permissions.items.canEditMetadata(item: viewModel.item) == true
        }

        // MARK: - Can Manage Subtitles

        private var canManageSubtitles: Bool {
            viewModel.userSession?.user.permissions.items.canManageSubtitles(item: viewModel.item) == true
        }

        // MARK: - Deletion or Refreshing is Enabled

        private var enableMenu: Bool {
            canDelete || canRefresh
        }

        // MARK: - Has Trailers

        private var hasTrailers: Bool {
            if enabledTrailers.contains(.local), viewModel.localTrailers.isNotEmpty {
                return true
            }

            if enabledTrailers.contains(.external), viewModel.item.remoteTrailers?.isNotEmpty == true {
                return true
            }

            return false
        }

        private var supportsJellyseerrRequest: Bool {
            switch viewModel.item.type {
            case .movie, .series:
                true
            default:
                false
            }
        }

        private var jellyseerrConfigured: Bool {
            forcedJellyseerrBaseURL.isNotEmpty && forcedJellyseerrAPIKey.isNotEmpty
        }

        private var jellyseerrButtonTitle: String {
            if isRequestingInJellyseerr {
                "Requesting"
            } else if requestedInJellyseerr {
                "Requested"
            } else {
                "Request"
            }
        }

        // MARK: - Initializer

        init(viewModel: ItemViewModel) {
            self.viewModel = viewModel
            self._deleteViewModel = StateObject(wrappedValue: .init(item: viewModel.item))
            self._metadataViewModel = StateObject(wrappedValue: .init(item: viewModel.item))
        }

        // MARK: - Body

        var body: some View {
            HStack(alignment: .center, spacing: 30) {

                // MARK: Toggle Played

                if viewModel.item.canBePlayed {
                    let isCheckmarkSelected = viewModel.item.userData?.isPlayed == true

                    Button(L10n.played, systemImage: "checkmark") {
                        viewModel.send(.toggleIsPlayed)
                    }
                    .buttonStyle(.tintedMaterial(tint: Color.jellyfinPurple, foregroundColor: .primary))
                    .isSelected(isCheckmarkSelected)
                    .frame(minWidth: 100, maxWidth: .infinity)
                }

                // MARK: Toggle Favorite

                let isHeartSelected = viewModel.item.userData?.isFavorite == true

                Button(L10n.favorited, systemImage: isHeartSelected ? "heart.fill" : "heart") {
                    viewModel.send(.toggleIsFavorite)
                }
                .buttonStyle(.tintedMaterial(tint: .pink, foregroundColor: .primary))
                .isSelected(isHeartSelected)
                .frame(minWidth: 100, maxWidth: .infinity)

                // MARK: Watch a Trailer

                if hasTrailers {
                    TrailerMenu(
                        localTrailers: viewModel.localTrailers,
                        externalTrailers: viewModel.item.remoteTrailers ?? []
                    )
                    .buttonStyle(.tintedMaterial(tint: .pink, foregroundColor: .primary))
                    .frame(minWidth: 100, maxWidth: .infinity)
                }

                if supportsJellyseerrRequest {
                    Button(jellyseerrButtonTitle, systemImage: "plus.circle") {
                        requestInJellyseerr()
                    }
                    .buttonStyle(.tintedMaterial(tint: .orange, foregroundColor: .primary))
                    .isSelected(requestedInJellyseerr)
                    .enabled(jellyseerrConfigured && !isRequestingInJellyseerr)
                    .frame(minWidth: 100, maxWidth: .infinity)
                }

                // MARK: Advanced Options

                if enableMenu {
                    Menu {
                        if canRefresh || canManageSubtitles {
                            Section(L10n.manage) {
                                if canRefresh {
                                    Button(L10n.refreshMetadata, systemImage: "arrow.clockwise") {
                                        router.route(to: .itemMetadataRefresh(viewModel: metadataViewModel))
                                    }
                                }

                                if canManageSubtitles {
                                    Button(L10n.subtitles, systemImage: "textformat") {
                                        router.route(
                                            to: .searchSubtitle(
                                                viewModel: .init(item: viewModel.item)
                                            )
                                        )
                                    }
                                }
                            }
                        }

                        if canDelete {
                            Section {
                                Button(L10n.delete, systemImage: "trash", role: .destructive) {
                                    showConfirmationDialog = true
                                }
                            }
                        }
                    } label: {
                        Label(L10n.advanced, systemImage: "ellipsis")
                            .rotationEffect(.degrees(90))
                    }
                    .buttonStyle(.material)
                    .frame(width: 60, height: 100)
                }
            }
            .frame(height: 100)
            .labelStyle(.iconOnly)
            .font(.title3)
            .fontWeight(.semibold)
            .confirmationDialog(
                L10n.deleteItemConfirmationMessage,
                isPresented: $showConfirmationDialog,
                titleVisibility: .visible
            ) {
                Button(L10n.confirm, role: .destructive) {
                    deleteViewModel.send(.delete)
                }
                Button(L10n.cancel, role: .cancel) {}
            }
            .onReceive(deleteViewModel.events) { event in
                switch event {
                case let .error(eventError):
                    error = eventError
                case .deleted:
                    router.dismiss()
                }
            }
            .errorMessage($error)
        }

        private func requestInJellyseerr() {
            guard jellyseerrConfigured, !isRequestingInJellyseerr else { return }

            isRequestingInJellyseerr = true
            requestedInJellyseerr = false

            Task {
                do {
                    let client = try JellyseerrClient(
                        baseURLString: forcedJellyseerrBaseURL,
                        apiKey: forcedJellyseerrAPIKey
                    )

                    _ = try await client.request(item: viewModel.item)

                    await MainActor.run {
                        isRequestingInJellyseerr = false
                        requestedInJellyseerr = true
                    }
                } catch {
                    await MainActor.run {
                        isRequestingInJellyseerr = false
                        requestedInJellyseerr = false
                        self.error = error
                    }
                }
            }
        }
    }
}

private struct JellyseerrClient {

    private struct SearchResponse: Decodable {
        let results: [SearchResult]
    }

    private struct SearchResult: Decodable {
        let id: Int
        let mediaType: String
        let title: String?
        let name: String?
        let releaseDate: String?
        let firstAirDate: String?
        let mediaInfo: MediaInfo?
    }

    private struct MediaInfo: Decodable {
        let status: Int?
    }

    private struct RequestPayload: Encodable {
        let mediaType: String
        let mediaId: Int
    }

    private struct RequestResponse: Decodable {
        let id: Int
    }

    private let apiKey: String
    private let baseURL: URL

    init(baseURLString: String, apiKey: String) throws {
        let normalizedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalizedAPIKey.isNotEmpty else {
            throw ErrorMessage("Jellyseerr API key is empty.")
        }

        let normalizedBase = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalizedBase.isNotEmpty else {
            throw ErrorMessage("Jellyseerr URL is empty.")
        }

        let baseWithScheme: String = if normalizedBase.contains("://") {
            normalizedBase
        } else {
            "http://\(normalizedBase)"
        }

        guard let parsedURL = URL(string: baseWithScheme) else {
            throw ErrorMessage("Jellyseerr URL is invalid.")
        }

        var components = URLComponents(url: parsedURL, resolvingAgainstBaseURL: false)
        var path = components?.path ?? ""
        path = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))

        if path.hasSuffix("api/v1") {
            path.removeLast("api/v1".count)
            path = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        }

        components?.path = path.isEmpty ? "" : "/\(path)"

        guard let finalURL = components?.url else {
            throw ErrorMessage("Jellyseerr URL is invalid.")
        }

        self.baseURL = finalURL
        self.apiKey = normalizedAPIKey
    }

    func request(item: BaseItemDto) async throws -> Int {
        let mediaType: String = switch item.type {
        case .movie:
            "movie"
        case .series:
            "tv"
        default:
            throw ErrorMessage("Only movies and series can be requested.")
        }

        let searchResults = try await search(
            query: item.displayTitle,
            mediaType: mediaType
        )

        guard let bestMatch = bestMatch(
            item: item,
            mediaType: mediaType,
            candidates: searchResults
        ) else {
            throw ErrorMessage("No matching title found in Jellyseerr search results.")
        }

        if let status = bestMatch.mediaInfo?.status {
            switch status {
            case 5:
                throw ErrorMessage("This title is already available.")
            case 2, 3, 4:
                throw ErrorMessage("This title is already requested.")
            default:
                break
            }
        }

        return try await createRequest(mediaType: mediaType, mediaID: bestMatch.id)
    }

    private func search(query: String, mediaType: String) async throws -> [SearchResult] {
        var request = try makeRequest(path: "/search", method: "GET") { components in
            var next = components
            next.queryItems = [
                .init(name: "query", value: query),
                .init(name: "page", value: "1"),
            ]
            return next
        }

        request.setValue(apiKey, forHTTPHeaderField: "X-Api-Key")

        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response, data: data)

        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)
        return decoded.results.filter { $0.mediaType == mediaType }
    }

    private func createRequest(mediaType: String, mediaID: Int) async throws -> Int {
        let payload = RequestPayload(mediaType: mediaType, mediaId: mediaID)
        let body = try JSONEncoder().encode(payload)

        var request = try makeRequest(path: "/request", method: "POST")
        request.setValue(apiKey, forHTTPHeaderField: "X-Api-Key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        try validateResponse(response, data: data)

        let decoded = try JSONDecoder().decode(RequestResponse.self, from: data)
        return decoded.id
    }

    private func makeRequest(
        path: String,
        method: String,
        customize: ((URLComponents) -> URLComponents)? = nil
    ) throws -> URLRequest {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw ErrorMessage("Unable to build Jellyseerr request URL.")
        }

        let basePath = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let endpoint = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        components.path = "/" + [basePath, "api/v1", endpoint].filter(\.isNotEmpty).joined(separator: "/")

        if let customize {
            components = customize(components)
        }

        guard let url = components.url else {
            throw ErrorMessage("Unable to build Jellyseerr request URL.")
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    private func validateResponse(_ response: URLResponse, data: Data) throws {
        guard let response = response as? HTTPURLResponse else {
            throw ErrorMessage("Jellyseerr returned an invalid response.")
        }

        guard (200 ... 299).contains(response.statusCode) else {
            let message = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines)

            if let message, message.isNotEmpty {
                throw ErrorMessage("Jellyseerr error (\(response.statusCode)): \(message)")
            } else {
                throw ErrorMessage("Jellyseerr error (\(response.statusCode)).")
            }
        }
    }

    private func bestMatch(item: BaseItemDto, mediaType: String, candidates: [SearchResult]) -> SearchResult? {
        let targetTitle = normalized(item.displayTitle)
        let targetYear = Int(item.premiereDateYear ?? "")

        return candidates.max { lhs, rhs in
            score(candidate: lhs, targetTitle: targetTitle, targetYear: targetYear) <
                score(candidate: rhs, targetTitle: targetTitle, targetYear: targetYear)
        }
    }

    private func score(candidate: SearchResult, targetTitle: String, targetYear: Int?) -> Int {
        let candidateTitle = normalized(candidate.title ?? candidate.name ?? "")
        let candidateYear = yearValue(from: candidate.releaseDate ?? candidate.firstAirDate)

        var total = 0

        if candidateTitle == targetTitle {
            total += 6
        } else if candidateTitle.contains(targetTitle) || targetTitle.contains(candidateTitle) {
            total += 3
        }

        if let targetYear, let candidateYear {
            if targetYear == candidateYear {
                total += 4
            } else if abs(targetYear - candidateYear) == 1 {
                total += 2
            }
        }

        return total
    }

    private func yearValue(from date: String?) -> Int? {
        guard let date, date.count >= 4 else { return nil }
        return Int(date.prefix(4))
    }

    private func normalized(_ text: String) -> String {
        text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
