# Swiftfin tvOS Session Notes

## Repo + branch
- Repo path: `/Users/timothylong/Swiftfin`
- Active branch: `ui-tvos-redesign-home`
- Working mode: local testing (no PR flow)

## What was implemented

### 1) tvOS visual redesign (Netflix-inspired direction)
- Home/background styling updated toward cinematic look.
- Left-side vertical navigation rail added for tvOS shell.
- Home tab icon changed to Jellyfin logo (`jellyfin-blob-blue`).
- Left rail spacing/icons enlarged and made more natural.
- Removed square highlight blocks around left nav buttons.
- Removed shelf card backgrounds around rows for flatter rails.

### 2) Navigation behavior fixes
- Left rail now auto-switches tabs on focus highlight (no click needed).
- Stable tvOS library tab IDs added:
  - `library-tv-shows`
  - `library-movies`
- From `Media`, selecting TV/Movies library folders now switches tabs instead of pushing a separate page, to keep the rail visible.

### 3) Server URL duplicate behavior
- Removed duplicate-server blocking prompt.
- If same Jellyfin server ID is detected, app now auto-adds new URL and continues sign-in flow.

### 4) Warning cleanup pass
- Large warning reduction completed.
- `xcodebuild` for `Swiftfin tvOS` now succeeds.
- Remaining warning seen is Xcode metadata/tooling related:
  - `Metadata extraction skipped. No AppIntents.framework dependency found.`

## Key files changed this session
- `Shared/Coordinators/Tabs/MainTabView.swift`
- `Shared/Coordinators/Tabs/TabItem.swift`
- `Swiftfin tvOS/Views/HomeView/HomeView.swift`
- `Swiftfin tvOS/Components/PosterHStack.swift`
- `Shared/Views/MediaView/MediaView.swift`
- `Shared/ViewModels/ConnectToServerViewModel.swift`
- `Shared/Views/ConnecToServerView/ConnectToServerView.swift`
- `Shared/Extensions/Button.swift`
- `Shared/Components/ChevronButton.swift`
- `Swiftfin tvOS/Views/LearnMoreModal.swift`
- `Shared/Components/Marquee.swift`
- `Shared/Components/TruncatedText.swift`
- `Shared/Extensions/ViewExtensions/Modifiers/OnScenePhaseChangedModifier.swift`
- `Shared/ViewModels/ItemViewModel/SeriesItemViewModel.swift`
- `Swiftfin tvOS/Views/ItemView/Components/SpecialFeaturesHStack.swift`
- `Swiftfin tvOS/Views/ChannelLibraryView/ChannelLibraryView.swift`
- `Shared/SwiftfinStore/SwiftinStore+UserState.swift`
- `Shared/Objects/MediaPlayerManager/MediaPlayerProxy/MediaPlayerProxy+AVPlayer.swift`

## Build / run
```bash
cd /Users/timothylong/Swiftfin
git checkout ui-tvos-redesign-home
open Swiftfin.xcodeproj
```

In Xcode:
1. Scheme: `Swiftfin tvOS`
2. Destination: Apple TV simulator (tvOS 26.x)
3. Run: `Cmd+R`

## Notes about Tailscale in simulator
- You do not install Tailscale inside Apple TV simulator.
- Simulator uses Mac network stack.
- If Mac can reach the Tailscale-hosted Jellyfin URL/port, simulator should too.

## Next TODO ideas
- Continue Netflix-style polish:
  - stronger hero CTA layout (`Play`, `More info`)
  - row typography + focus animation tuning
  - consistent details-page styling
- Optional: hide UDP/discovery log noise in Debug builds.

