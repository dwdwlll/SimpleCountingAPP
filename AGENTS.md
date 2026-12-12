# AGENTS.md

## Project Overview

SimpleCountingAPP is a SwiftUI iOS counting app with an optional Flask backend.

- iOS app source lives in `SimpleCountingAPP/`.
- Xcode project lives at `SimpleCountingAPP.xcodeproj`.
- Backend source lives in `backend/`.
- The app must keep a usable offline path through guest mode.

## Core Product Rules

- Guest mode is a first-class offline mode.
- Users can enter guest mode from the login screen without network access.
- Guest users can create, delete, and use counting items normally.
- Guest data is local-only and should stay separated from logged-in user data.
- Features that depend on account/payment state, such as skin shop purchases, must prompt the user to log in instead of failing silently.
- Do not introduce a network requirement into the basic counting flow.

## Current App Architecture

- `Models/AuthState.swift`
  - Owns authentication state.
  - Tracks logged-in vs guest state.
  - Provides `storageUserId` for per-user local storage.
- `ViewModels/CountItemStore.swift`
  - Stores counting items in `UserDefaults`.
  - Keys are scoped by the current storage user id.
- `ViewModels/SkinStore.swift`
  - Stores selected and purchased skin state in `UserDefaults`.
  - Keys are scoped by the current storage user id.
- `Views/LoginView.swift`
  - Supports normal login/register and guest mode entry.
- `Views/ContentView.swift`
  - Main list of counting items.
  - Gates skin shop access for guest users.
- `Views/CountingView.swift`
  - Counter detail screen.
  - Includes a local seconds timer labeled `距离上次重置`.
  - Timer resets when the user taps increment, decrement, or reset.
- `Views/SkinShopView.swift`
  - Skin browsing and purchase UI.
  - Must guard account-only actions for guest users.
- `Services/NetworkService.swift`
  - Contains backend auth and payment requests.
  - Current development base URL is `http://localhost:5678`.

## Swift Code Style

- Prefer small SwiftUI views with local state kept close to where it is used.
- Keep simple local-only app state in `@State` or `@StateObject` as appropriate.
- Use `@ObservedObject` only when ownership is held by a parent view.
- Keep persistence logic in stores or models, not directly inside views unless the state is purely visual.
- Keep user-facing Chinese text consistent with the existing app wording.
- Avoid adding dependencies unless they are clearly necessary.
- Do not store server secrets, payment secrets, or Stripe secret keys in the iOS client.
- Do not silently swallow user-facing errors in new account/payment flows; show an alert or visible state.
- Keep guest behavior explicit with `authState.isGuest`; do not infer it from a missing token alone.

## Offline Mode Requirements

- Basic counting must work without the backend running.
- Guest mode must not call `NetworkService`.
- Local guest storage should use the guest storage identity from `AuthState.storageUserId`.
- Account-only features should remain visible only when useful, but must clearly explain that login is required.
- If adding new features, decide whether each one is:
  - Offline and available to guests.
  - Account-only and gated for guests.
  - Backend-dependent and unavailable offline.

## Build And Verification

Use this command from the repository root:

```sh
xcodebuild -project SimpleCountingAPP.xcodeproj -scheme SimpleCountingAPP -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' build
```

Known simulator used during recent testing:

- Device: `iPhone 17`
- Runtime: `iOS 26.0`
- UDID: `65C361B5-C9F0-4A1C-AEEF-A1E7DDC19569`

Install and launch the simulator build:

```sh
xcrun simctl boot 65C361B5-C9F0-4A1C-AEEF-A1E7DDC19569 || true
xcrun simctl bootstatus 65C361B5-C9F0-4A1C-AEEF-A1E7DDC19569 -b
xcrun simctl install 65C361B5-C9F0-4A1C-AEEF-A1E7DDC19569 ~/Library/Developer/Xcode/DerivedData/SimpleCountingAPP-aousgqixwqqmtccyeinbusoxqpmh/Build/Products/Debug-iphonesimulator/SimpleCountingAPP.app
xcrun simctl launch 65C361B5-C9F0-4A1C-AEEF-A1E7DDC19569 com.example.SimpleCountingAPP
open -a Simulator
```

## Backend Notes

- Backend defaults to port `5678` via `FLASK_PORT`.
- iOS simulator can reach Mac localhost with the current `http://localhost:5678` setting.
- Real devices cannot use that localhost value to reach the Mac backend.
- Backend payment flows call Stripe and are not offline-capable.

## Repository Hygiene

- The worktree may contain unrelated user changes. Do not revert them.
- Keep edits focused on files relevant to the request.
- Run a build after Swift changes when practical.
- Prefer `rg` for code searches.
- Prefer `apply_patch` for manual file edits.
