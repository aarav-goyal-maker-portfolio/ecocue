# iOS home-screen widget — one-time Xcode setup

The Android widget works out of the box. iOS needs a Widget Extension
target, which can only be created safely through Xcode (hand-editing
project.pbxproj is how projects get corrupted), plus an App Group, which
needs your Apple developer account. All the code is already written at
`ios/StreakWidget/StreakWidget.swift` — this is ~5 minutes of clicking.

## Steps

1. Open `ios/Runner.xcworkspace` in Xcode.
2. **File → New → Target…** → search "Widget Extension" → Next.
   - Product Name: `StreakWidget`
   - UNCHECK "Include Configuration App Intent" (we use a static widget)
   - Finish. When asked to activate the scheme, click Activate.
3. Xcode generated `StreakWidget/StreakWidget.swift` (and possibly
   `StreakWidgetBundle.swift` / `AppIntent.swift`). Delete the generated
   Swift files' *contents* approach: simplest is to delete the generated
   `.swift` files from the new group (Move to Trash), then right-click the
   `StreakWidget` group → **Add Files to "Runner"…** → select
   `ios/StreakWidget/StreakWidget.swift` → make sure ONLY the
   **StreakWidget** target is checked.
   (The file has `@main`, so there must be no other `@main` in the target —
   that's why the generated bundle file must go.)
4. **App Group** (both targets):
   - Select the **Runner** target → Signing & Capabilities → + Capability →
     App Groups → add `group.com.ecocue.health`.
   - Select the **StreakWidget** target → same thing → add the SAME group.
   - Xcode updates provisioning automatically with your account.
5. In the StreakWidget target's General tab, set the minimum iOS version
   to 17.0 (the widget uses `containerBackground`, iOS 17+; the widget
   simply won't be offered on older iOS, the app itself is unaffected).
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

- Widget shows placeholder zeros → the App Group isn't attached to both
  targets, or the group id differs from `group.com.ecocue.health`.
- "Multiple commands produce…"/duplicate `@main` build error → a generated
  `StreakWidgetBundle.swift` survived step 3; delete it from the target.
