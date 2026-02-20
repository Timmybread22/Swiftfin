//
// Swiftfin is subject to the terms of the Mozilla Public
// License, v2.0. If a copy of the MPL was not distributed with this
// file, you can obtain one at https://mozilla.org/MPL/2.0/.
//
// Copyright (c) 2026 Jellyfin & Jellyfin Contributors
//

import Factory
import SwiftUI
#if os(tvOS)
import UIKit
#endif

// TODO: move popup to router
//       - or, make tab view environment object

// TODO: fix weird tvOS icon rendering
struct MainTabView: View {

    #if os(iOS)
    @StateObject
    private var tabCoordinator = TabCoordinator {
        TabItem.home
        TabItem.search
        TabItem.media
    }
    #else
    @FocusState
    private var focusedTabID: String?
    @State
    private var isPresentingExitPrompt = false
    @State
    private var lastExitCommandDate: Date = .distantPast

    @StateObject
    private var tabCoordinator = TabCoordinator {
        TabItem.home
        TabItem.library(
            id: "library-tv-shows",
            title: L10n.tvShowsCapitalized,
            systemName: "tv",
            filters: .init(itemTypes: [.series])
        )
        TabItem.library(
            id: "library-movies",
            title: L10n.movies,
            systemName: "film",
            filters: .init(itemTypes: [.movie])
        )
        TabItem.search
        TabItem.media
        TabItem.settings
    }
    #endif

    @ViewBuilder
    var body: some View {
        #if os(tvOS)
        tvOSBody
        #else
        TabView(selection: $tabCoordinator.selectedTabID) {
            ForEach(tabCoordinator.tabs, id: \.item.id) { tab in
                NavigationInjectionView(
                    coordinator: tab.coordinator
                ) {
                    tab.item.content
                }
                .environmentObject(tabCoordinator)
                .environment(\.tabItemSelected, tab.publisher)
                .tabItem {
                    Label(
                        tab.item.title,
                        systemImage: tab.item.systemImage
                    )
                    .labelStyle(tab.item.labelStyle)
                    .symbolRenderingMode(.monochrome)
                    .eraseToAnyView()
                }
                .tag(tab.item.id)
            }
        }
        #endif
    }
}

#if os(tvOS)
extension MainTabView {

    private enum SidebarLook {
        static let railWidth: CGFloat = 138
        static let iconSize: CGFloat = 34
        static let buttonSize: CGFloat = 80
        static let itemSpacing: CGFloat = 30
        static let verticalPadding: CGFloat = 28
        static let contentLeadingInset: CGFloat = 20
        static let selectionBarWidth: CGFloat = 28
        static let selectionBarHeight: CGFloat = 3
    }

    @ViewBuilder
    private var tvOSBody: some View {
        HStack(spacing: 0) {
            VStack(spacing: SidebarLook.itemSpacing) {
                Spacer(minLength: 0)

                ForEach(tabCoordinator.tabs, id: \.item.id) { tab in
                    let isSelected = tabCoordinator.selectedTabID == tab.item.id
                    let isFocused = focusedTabID == tab.item.id

                    Button {
                        tabCoordinator.selectedTabID = tab.item.id
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: tab.item.systemImage)
                                .font(.system(size: SidebarLook.iconSize, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(isFocused ? 1.0 : 0.9))

                            Rectangle()
                                .fill(Color.red)
                                .frame(width: SidebarLook.selectionBarWidth, height: SidebarLook.selectionBarHeight)
                                .opacity(isSelected ? 1 : 0)
                        }
                        .frame(width: SidebarLook.buttonSize, height: SidebarLook.buttonSize)
                        .animation(.easeOut(duration: 0.14), value: isFocused)
                        .animation(.easeOut(duration: 0.14), value: isSelected)
                    }
                    .buttonStyle(.plain)
                    .focused($focusedTabID, equals: tab.item.id)
                }

                Spacer(minLength: 0)
            }
            .padding(.vertical, SidebarLook.verticalPadding)
            .frame(width: SidebarLook.railWidth)
            .background(Color.black)

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.20),
                            Color.clear,
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 1)
                .ignoresSafeArea()

            ZStack {
                ForEach(tabCoordinator.tabs, id: \.item.id) { tab in
                    NavigationInjectionView(
                        coordinator: tab.coordinator
                    ) {
                        tab.item.content
                    }
                    .environmentObject(tabCoordinator)
                    .environment(\.tabItemSelected, tab.publisher)
                    .opacity(tabCoordinator.selectedTabID == tab.item.id ? 1 : 0)
                    .allowsHitTesting(tabCoordinator.selectedTabID == tab.item.id)
                }
            }
            .padding(.leading, SidebarLook.contentLeadingInset)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear {
            if tabCoordinator.selectedTabID == nil {
                tabCoordinator.selectedTabID = tabCoordinator.tabs.first?.item.id
            }
            focusedTabID = tabCoordinator.selectedTabID
        }
        .onChange(of: focusedTabID) { _, newValue in
            guard let newValue else { return }
            tabCoordinator.selectedTabID = newValue
        }
        .onExitCommand {
            let now = Date()
            guard now.timeIntervalSince(lastExitCommandDate) > 0.8 else { return }
            lastExitCommandDate = now

            guard let selectedTab = tabCoordinator.tabs.first(where: { $0.item.id == tabCoordinator.selectedTabID }) else {
                return
            }

            // Always consume tvOS back/menu by stepping backward inside app first.
            if selectedTab.coordinator.goBack() {
                return
            }

            // If already at a tab root, go to Home instead of exiting immediately.
            if tabCoordinator.selectedTabID != "home" {
                tabCoordinator.selectedTabID = "home"
                focusedTabID = "home"
                return
            }

            isPresentingExitPrompt = true
        }
        .alert("Exit Swiftfin?", isPresented: $isPresentingExitPrompt) {
            Button("No", role: .cancel) {}
            Button("Yes", role: .destructive) {
                UIApplication.shared.perform(#selector(NSXPCConnection.suspend))
            }
        } message: {
            Text("Are you sure you want to exit?")
        }
    }
}
#endif
