# iOS home-screen widget — one-time Xcode setup

The Android widget works out of the box. iOS needs a Widget Extension
target, which can only be created safely through Xcode, plus an App Group,
which needs the Apple developer account. All the code is already written
at `ios/StreakWidget/StreakWidget.swift` — this is ~5 minutes of clicking.

Note for modern Xcode (16+): new targets use **synchronized folders** —
whatever files exist on disk in `ios/StreakWidget/` are automatically part
of the target. There is no "Add Files to project" step and no
target-membership checkbox.

## Steps

1. Open `ios/Runner.xcworkspace` in Xcode.
2. **File → New → Target…** → search "Widget Extension" → Next.
   - Product Name: `StreakWidget`
   - UNCHECK "Include Configuration App Intent" (we use a static widget)
   - Finish. When asked to activate the scheme, click Activate.
3. Xcode generates its own Swift files inside `ios/StreakWidget/`
   (`StreakWidget.swift`, maybe `StreakWidgetBundle.swift` /
   `AppIntent.swift`). Delete every generated `.swift` file (Move to
   Trash) — our file has `@main`, so no other `@main` may remain. Keep
   `Assets.xcassets` and `Info.plist`.
   ⚠️ If our `StreakWidget.swift` was already in the folder, Xcode's
   generation + this deletion can take it out too. Restore it with:
   `git checkout HEAD -- ios/StreakWidget/StreakWidget.swift`
   Because the folder is synchronized, the restored file is picked up
   automatically (restart Xcode if it doesn't appear in the sidebar).
4. **App Group** (both targets): click the blue **Runner** project icon at
   the top of the sidebar; in the TARGETS list:
   - **Runner** → Signing & Capabilities → + Capability → App Groups →
     "+" → `group.com.ecocue.health`.
   - **StreakWidgetExtension** → same thing, same group id.
   - Xcode updates provisioning automatically with your account.
5. **StreakWidgetExtension** → General → Minimum Deployments → iOS 17.0
   (the widget uses `containerBackground`; older iOS simply won't offer
   the widget, the app itself is unaffected).
6. Build & run the Runner scheme on a device, then long-press the home
   screen → + → search "EcoCue" → add the widget.

## How data flows

- Flutter writes `streak`, `today_kg`, `logged_day` through the
  `home_widget` plugin into the App Group's UserDefaults
  (`lib/services/streak_widget_service.dart`), on every points-profile
  refresh and daily-log submit, then asks WidgetKit to reload.
- The widget also refreshes itself hourly, recomputing "logged today"
  from `logged_day` vs the current date, so it flips back to
  "Tap to log today" after midnight without the app running.
- The widget `kind` is `EcoCueStreakWidget` — if you rename it, update
  `StreakWidgetService._iosWidgetKind` to match.

## Troubleshooting

- `StreakWidget.swift` not visible under the StreakWidget folder in the
  sidebar → the file is missing on disk (restore per step 3) or Xcode
  hasn't rescanned — quit and reopen the workspace.
- Widget shows placeholder zeros → the App Group isn't attached to both
  targets, or the group id differs from `group.com.ecocue.health`.
- Duplicate `@main` / "'main' attribute can only apply to one type" →
  a generated `StreakWidgetBundle.swift` survived step 3; delete it.
