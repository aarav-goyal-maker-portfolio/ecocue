# EcoCue Revival Roadmap

## Context

EcoCue launched Jan 2026 (v3.6.1) and has gone stagnant — few updates, falling usage. The goal is to make it genuinely useful and competitive as a top climate app. A full audit (Flutter app in `lib/`, Node/Express + Firestore backend in `backend/`, live at `bckn.bytespheredigital.com`) surfaced problems in four areas, all verified at file:line:

- **Security:** committed live credentials, disabled rate limiting, several unauthenticated/under-authorized endpoints, client-mintable points.
- **Correctness:** three conflicting definitions of "today," non-atomic points writes, challenges that either double-complete or can never progress, DST-broken reminders.
- **Methodology:** the CO₂ numbers users see are wrong — flights/hotels double-counted between baseline and daily logs, an 8×-too-high TV factor, an electricity model where logging AC/appliances usually changes nothing, and a country comparison that pits personal consumption against national industrial inventories so everyone reads "below average."
- **UX/product:** the notification-permission screen is unreachable so **every reminder fires into the void**; the daily log can't be edited or backfilled and is a 7-section form every time; guest mode dead-ends; dark mode has invisible text.

**Sequencing principle:** backend deploys are instant; app-store releases lag days. So the earliest phases are backend-only and stop active bleeding (secrets, exploits, broken challenges, dead notifications), and the visible product wins come in three planned app releases. Total scope ~9–10 weeks, solo dev.

**Release train:** **3.6.2** (small revival patch, ~end of week 2) → **3.7.0** (the daily-loop release, ~week 5–6) → **3.8.0** (engagement, ~week 8). `/api/app-version` minVersion is raised only *after* each release is stable, and only past 3.6.2 (which first fixes the hardcoded version string in `version_service.dart:9`).

**Only new dependencies:** backend `luxon`; app `flutter_timezone`, `package_info_plus`. No new infra — everything fits Express + node-cron + Firestore. `express-rate-limit@8`, `permission_handler`, and `timezone` are already installed.

---

## Status — PLAN FINISHED (2026-08-01) ✅

**ALL SEVEN PHASES COMPLETE + store-ready pass + retention pass, shipped to main and verified on the owner's iPhone (2026-08-01).** Phase 6 (design system + accessibility) landed as commits `fdffe46`…`54cdb8b`; the app ships as one 3.8.0 release (`3.8.0+2026073103`).

**Retention pass (2026-08-01, `8a92fd7`…`3ced14b`) — the plan's closing work:**
- **Relatable equivalents** (`utils/carbon_equivalents.dart`): tappable cycling pill ("≈ driving 39 km…") on the result hero + goal preview (deliberately NOT on the dashboard).
- **Goal setting:** `PUT /api/user/goal` (Joi, 0.5–200, null clears) → `dailyTargetKg`; `/set-goal` screen (baseline presets / 2030 target / custom, ⓘ dialog explaining comparableDaily vs survey total); dashboard on-track chip + dashed chart goal line.
- **Home-screen streak widget:** `home_widget` + `StreakWidgetService` (streak/today/logged-day + last-7-days chart JSON pushed from points refresh, daily-log submit, dashboard summary load). Android: bitmap bar chart in `StreakWidgetProvider`, one-tap system pin via MethodChannel `com.ecocue.health/widget`. iOS: SwiftUI chart (medium) + week-dots (small), `ios/StreakWidget/` synchronized folder, App Group `group.com.ecocue.health`; the Runner build-phase order fix (Embed Foundation Extensions above Thin Binary) is committed in the pbxproj. **Verified working on the owner's iPhone.**
- **Onboarding now ends:** survey result → `/set-goal?onboarding=true` (goal + widget pitch styled as a widget preview) → notification pitch (its only remaining trigger — the Phase-3 after-first-log fallback is deleted) → dashboard.

**Still owed before store submission:** Android device pass (widget render/pin, light+dark smoke — all Android widget code is compile-verified only), confirm VM backend is deployed (goal + block endpoints), store listing/screenshots, then post-stability: minVersion raise and the legacy-path deletions (v1 daily-log format, legacy calc, unauth parse-bill). Top open product P0: image/video upload moderation.

**Phase 6 deltas vs. plan text:**
- **Tokens are now the only system.** The 45-getter `AppThemeExtension` layer and the ~180-line `AppColors` light/dark catalog are deleted; `AppColors` retains 2 theme-invariant decor consts (`ecoPointsGold`, `postLikedColor`). Both ThemeData are built by one `_buildTheme(EcoColors, Brightness)` (explicit ColorScheme + component themes for buttons/inputs/nav/dialogs/sheets/snackbars/switches/FAB), so light/dark parity is structural. `app_theme.dart` re-exports `semantic_colors.dart`.
- **Deliberate unifications (contrast wins, small pixel changes):** light action green 4CAF50 → accent 2E7D32 (2.78:1 → 5.13:1 on white); dark elevated-button text white → onAccent black on 3BB814 (2.61 → 8.05); four divergent input fills → one `field` role (new 14th token: light EAF1E7 / dark 2B3630); light textSecondary 154008 → 5A6B57 (was darker than textPrimary — inverted hierarchy; now 5.2:1); light success → 2E7D32, light warning FF9800 → B45309 (both were sub-3:1 as text); inactive nav 9EC794 → textSecondary.
- **Typography:** Lexend is ThemeData-level with a full role TextTheme; ~700 redundant inline `fontFamily` stripped (kept in the 9 RichText files + dashboard tooltip, which don't inherit); Manrope/Raleway assets and declarations deleted (~1.2 MB bundled, ~3.5 MB repo); Lexend OFL retained. textScaler clamped 0.85–1.4 in `MaterialApp.builder`. Sub-11px text retired (27 sites → 11 floor). Full "22 sizes → ramp" per-site collapse remains incremental — the themed ramp exists; migrate screens to `textTheme` roles opportunistically.
- **Theme default:** fresh installs (and never-toggled users) follow the system; an explicit pre-3.8 choice is honored; settings has a System/Light/Dark segmented control behind one `ThemeProvider.setMode` API.
- **Shared kit (D6):** `widgets/common/{app_snack_bar,primary_button,app_back_button}.dart`. AppSnackBar (typed, iconed, floating) rolled out to all off-theme/colored sites and main flows (~40 sites incl. all 15 in settings and 12 in the auth widgets); remaining plain snackbars inherit the new global SnackBarTheme. PrimaryButton/AppBackButton are for new code + opportunistic retrofit.
- **Result twins merged (Phase-4 leftover):** `widgets/carbon_result/result_widgets.dart` holds background/painter/header/glass-buttons/breakdown/info-card/invalid-state/share-pipeline; both pages are now thin flow shells (~1100 → ~350/420 lines).
- **Settings regrouped (U10):** Profile / Preferences / Community / Support & Legal / Account danger zone (warning/error rows for Reset/Delete); the 3 duplicated confirmation bottom-sheets → one `_confirmSheet`. Added a **Terms of Service** entry (route existed, was unreachable — App Store 1.2) and **referral share via system share sheet** (+ copy).
- **A11y:** Semantics on custom nav items (button/selected), result glass buttons, daily-log steppers; stepper hit areas 24/32 → 40/44pt; remove-row buttons 44pt + tooltips. GestureDetector→button conversions done on shared components/nav/result; the rest (survey internals etc.) are incremental.
- **Opportunistic fixes rolled in** (from the same-day product audit): survey submit raw-TypeError + hardcoded-'India' comparison fallback; sign-in 'Status: 401' copy; community feed empty state + raw-$e copy + create-post crash with zero communities; dashboard FAB now opens the daily log (was About Us); 98 `print()` calls in token_manager/notification_service (leaking OAuth/FCM tokens) now kDebugMode-guarded; Info.plist duplicate `UIBackgroundModes` collapsed + dead top-level `NSAllowsArbitraryLoads` removed; `MaterialApp.title` 'EcoHealth' → 'EcoCue'.
- **Verification:** `flutter analyze` 0 errors/warnings (533 infos, down from 598 baseline); WCAG checks scripted for all text-role pairs (≥4.5:1); debug build compiles. Golden screenshots + VoiceOver/TalkBack smoke remain on the owner's device-test checklist.

**Post-plan store-ready work (2026-08-01, commits `acf1e9d` + `ffdef0a`):**
- **targetSdk 35 → 36** (Play requires 36 for updates from Aug 31 2026).
- **Timeouts on every HTTP call:** new `lib/services/timed_http.dart` (drop-in for package:http, 20s default on top-level calls) adopted by all 26 http-importing files; token_manager keeps raw http (its explicit 30s refresh timeouts must not be undercut — any future site needing >20s must do the same); the four multipart uploads got explicit 60s/120s timeouts.
- **Block-user end to end (App Store 1.2):** `users/{uid}.blockedUsers` + POST/DELETE `/api/user/block/:targetUid` + GET `/api/user/blocked`; `getAllPosts`/`getPostComments` filter blocked authors server-side with pagination cursors anchored to the raw page; app has Block on post/comment option sheets and a Settings → Blocked Users management screen (`/blocked-users`). **Backend must be deployed to the VM before this app build ships** (endpoints 404 until then).
- Sign-in social buttons (audit P0 #1) intentionally not built: owner confirmed the signup page's Google/Apple buttons serve returning users too (same flow both ways).

Environment change since the plan was written: the old ByteSphere host died. Backend now runs on a **GCP e2-micro VM** (us-central1, project `ecocue-eb2d3`) behind Caddy at **`ecocue-api.aaravgoyal.me`**, managed by pm2 (`ecocue-backend`). Deploy = push to GitHub, then on the VM: `git pull && pm2 restart ecocue-backend`. Runbook: `DEPLOY_BACKEND.md`.

Deltas vs. the original plan text:

- **Phase 0** (commits `5ecfd77`, `673638f`): code side complete. **Still owed (owner):** `backend/.env` is *still tracked in git* (untrack + `git filter-repo` purge per `SECURITY_ACTIONS.md` — coordinate with the VM clone: back up its `.env` before pulling a commit that deletes it) and secret rotation unconfirmed. Repo is private, so not urgent, but do it before any public exposure.
- **Phase 1** (commit `3509923`): complete. Extra fixes in `434330d`: account deletion rewritten (`recursiveDelete` — the old subcollection list orphaned `pointsLedger`/`events`; `scripts/cleanupOrphanedUserData.js` cleans historical orphans), email transporter hardened (explicit host/port, 10s timeouts, deletion email fire-and-forget; owner added `SMTP_IP_FAMILY=6` support — the VM is IPv6-only for SMTP), `scripts/testEmail.js` diagnostic, CORS rejections → 403. **Verify:** `pointsLedger` collection-group indexes (isoWeek, month) exist in Firestore — deploy via `backend/firebase.json` + `firebase deploy --only firestore:indexes --project ecocue-eb2d3`, or the leaderboard cron logs FAILED_PRECONDITION and falls back to slow per-user queries.
- **Phase 2** (app 3.6.2, committed as `d36e8c3`, version `3.6.2+2026073101`; store submission still pending): all 8 items done, plus:
  - **Survey resume (U4) is client-side**: SharedPreferences draft (answers + index, keyed per uid), restored on entry, cleared on submit/`?force=true`. The backend has no mid-survey state — `/api/onboarding/progress` only knows completed-or-not. Also fixed a latent `Map<dynamic,dynamic>` cast crash in survey submit.
  - **Notification ask moved to end of onboarding** (owner decision): result page → dashboard exit triggers the one-time pitch (`from=onboarding`); the after-first-daily-log ask remains as a pref-guarded fallback for 3.6.1 upgraders and converted guests.
  - **iOS 27/UIScene**: AppDelegate adopts `FlutterImplicitEngineDelegate` (fixes the iOS 27 SIGTRAP launch crash), calls `registerForRemoteNotifications()` at launch (swizzling is disabled via `FirebaseAppDelegateProxyEnabled=false`, and without this FCM `getToken()` hangs forever). `firebase_messaging` 16.0.0→**16.4.3** (16.0.0 predates UIScene support; 16.4.x fixes the `getInitialMessage` race that froze the permission page), `firebase_core` 4.12.1, `firebase_auth` 6.5.6, Firebase iOS SDK 12.15.0. Timeouts added across the whole permission/token chain so no await is unbounded.
  - **Watch item:** flutter/flutter#185048 — foreground `onMessage` delivery may not fire under implicit-engine plugin registration. Verify when testing reminders end-to-end; background delivery is unaffected.
- **Next actions:** build + submit 3.6.2 to the stores, raise minVersion only after it's stable. Phase 3 is backend-only and can start immediately in parallel.
- **Phase 3** (code-complete, awaiting deploy): `backend/src/services/carbon/{factors,sanitize,efLookup,baseline,dailyLog}.js` built; all four callers rewired; ~1670 duplicated lines deleted (incl. `utils/dailyLogCarbonCalculation.js`). Deltas vs. plan text: (a) country aliases live in `sanitize.js` as a read-time map — no `countryAliases.js` migration script needed; (b) the onboarding +50 bonus now goes through the points ledger (`onboarding_bonus` key) with a legacy-flag guard against double-mint — it had been missed in Phase 1; (c) `migrateGuestData`'s calc copy was *degraded* (flat 500 kg/flight, one car EF, most fuels/hotels/clothing ignored) — unified engine fixes migrated-guest baselines; (d) daily-log fuel defaults had missing unit conversions (LPG kg, gas therms → per-litre/kWh EFs unconverted) — fixed via shared `normalizeFuelUse`; (e) engines take an injected `getEf`, so the 14 golden-fixture tests (`test/carbon.test.js`) run without Firebase. Electricity daily model: `floor = max(2.0, 0.6×billDaily)×level + AC + appliances` (no more max() swallowing logged actions). Baselines upgrade lazily (write-once `methodologyVersion: 2`) on carbon-profile/dashboard reads. **Deploy verify:** `metrics/efFallbacks` stays ~zero for seeded countries; log flight → today spikes, baseline unchanged; +2h AC visibly moves electricity.

---

## Cross-cutting designs (referenced by phases)

### A. Canonical date/time — kill the three "today"s
Today's day is the user's **local calendar day** as `YYYY-MM-DD`, validated server-side against their IANA timezone.
- New `backend/src/utils/day.js` (+ `luxon`): `isValidDay`, `todayInTz(tz)`, `todayFor(user)` = `user.timezone || 'UTC'`, `addDays`, `diffDays` — pure string/calendar math, never `new Date(dateString)` again.
- Submit validation window: with `tz` → `date ∈ [today−1, today]` (yesterday-backfill allowed); without `tz` (3.6.1 clients) → `[utcToday−2, utcToday+1]`. Reject else (fixes S8/C6).
- **Streak = pure function of log-day doc IDs.** One `computeStreak(logDayIds, today)` used by submit, the nightly sweep, and dashboard read — deletes the three divergent reset rules (C7) and makes edit/backfill/resubmit consistent.
- Challenge check-ins use `todayFor(user)`, not UTC (C4).
- Migration `backend/scripts/recomputeStreaks.js`: recompute each user's streak from their `dailyLogs` doc IDs; idempotent (writes a `streakRecomputedAt` marker); points untouched.

### B. Points integrity — one auditable path
Append-only ledger `users/{uid}/pointsLedger/{key}` `{points, reason, refId, day, createdAt}` with **deterministic keys** (`daily_log_{day}`, `challenge_day_{id}_{day}`, `challenge_complete_{id}`, `streak_badge_{b}`, `post_{day}`, `referral_{uid}`, `legacy_balance`).
- New `backend/src/services/points.service.js` → `awardPoints(uid, {key, points, ...})` in a **Firestore transaction**: if the ledger key exists, no-op; else create it and `ecoPoints` via `FieldValue.increment`, plus `pointsWeek`/`pointsMonth` rollups. Replaces all five non-atomic get→update sites (C9).
- Idempotency is structural: same-day resubmit (C5) and daily-log-vs-check-in double count (C1) both collapse because they share a key per day.
- **Neuter `POST /api/gamification/update` (S4):** verified the live 3.6.1 client never calls it — keep the route + 200 shape, but ignore `carbonFootprint`; return current server-side profile, no mint, no streak bump.
- **Scalable leaderboard (C20):** snapshot docs `leaderboards/{all_time|weekly_{isoWeek}|monthly_{ym}}` (top-100 array + `totalParticipants`), rebuilt by a 15-min cron from indexed `collectionGroup` queries; weekly/monthly become honest **sums of period ledger points**, not all-time points among the recently-active. Migration `backfillLedgerBaseline.js` seeds one `legacy_balance` entry per user = current `ecoPoints` so displayed totals don't move.

### C. Methodology v2 — one engine, honest numbers
New package `backend/src/services/carbon/` consumed by `submitOnboarding`, `calculateCarbonOnly`, `migrateGuestData`, and `submitDailyLog` — **deletes the three ~350-line duplicate calc bodies** in `onboarding.controller.js` (M15):
- `factors.js` — all magic constants in one place, each with a source or `// ESTIMATE` tag; TV embodied dropped from 1502→~350 kg manufacture-only (M3); one mileage-bracket default (M10).
- `sanitize.js` — **one** `countryDocId()` (standardize on the `dailyLogCarbonCalculation.js:21-29` variant that matches seeded docs; alias script for divergent IDs — M8), `clampOccupancy()` applied once (fixes M11 NaN-500), diet-override whitelist (M7).
- `efLookup.js` — cached fetch returning `{value, source, docId}`; every fallback logged + counted in `metrics/efFallbacks` (M16).
- `baseline.js` — emits **two** numbers: `comparableDaily` (excludes flight/hotel events + device/clothing embodied) and `annualEstimate` (includes them). **This ends the double-count (M2):** daily log = today's actuals incl. full travel events; baseline = a typical day excluding events; dashboard compares only shared categories and shows travel as a separate line. Device/clothing amortization removed from daily logs entirely.
- `dailyLog.js` — electricity redesigned so **logged actions visibly move the number** (M4): bill kWh becomes a prior; today = fixed non-discretionary floor + logged AC kWh + logged appliance cycles; food per-meal = `dietDailyEF/3` scaling linearly (M7); home-fuel fallback parity with baseline (M9); legacy AC-key + missing-arg patches for surviving v1 traffic (C12/C13).
- **Country comparison honesty (M1):** keep the national number but relabel "Your country's per-person average — all sectors, incl. industry," and drive the verdict/emoji/color off global-target bands (~2.5 t/yr) instead.
- `methodologyVersion: 2` on profiles; stored baselines recompute lazily (write-once) on next dashboard read.

### D. Effortless daily log
Backend (lands in phases A–C): validation window + full upsert-recompute of `dailyLogData`, idempotent points via `daily_log_{day}`, streak-from-days.
App (3.7.0), splitting `daily_log_page.dart` (1792 L) into `lib/screens/helper_screens/daily_log/`: **Same-as-yesterday** one-tap, **edit today until local midnight**, **backfill yesterday** with streak grace, **draft autosave** to SharedPreferences (also fixes silently-dropped half-filled trips at `:1612` by prompting), **trip templates** seeded from onboarding commute, **collapsed optional sections**, **dashboard quick-log card**.

### E. Notification revival
- **Ask contextually after the first successful daily-log submit** (peak motivation): if permission not granted and a `notif_prompt_shown` pref is unset → `context.push('/notification-permission?from=daily-log')`. Rework the existing (polished, unreachable) `notification_permission_page.dart` to accept `from`, `pop()` instead of `go('/signup')` when pushed, and on grant call `requestPermission()` → `getToken()` → existing `ApiService.registerFcmToken()`.
- **Settings toggle** (`settings_page.dart:191-234`) must actually call `requestPermission()`, falling back to `openAppSettings()` (via installed `permission_handler`) when permanently denied.
- **Timezone:** `flutter_timezone` sends the real IANA name at login + each submit + `PUT /api/user/timezone`; delete the 11-entry offset→IANA table in `token_manager.dart:28-50`. Server recomputes `notificationTimeUTC` nightly with luxon (per-day offset — fixes the fixed-June-date DST drift at `scheduler.service.js:449`, C11) and re-creates the WriteBatch per 500 (C10).
- **Drop the silent streak penalty (U8):** delete the −5/−10 deduction in `checkBrokenStreaks`; replace with a **streak-freeze** token (start 1, +1 per 7-day streak, cap 2) consumed by the nightly per-user-tz sweep; write `users/{uid}/events/{...}` docs and send a *kind* FCM only for streaks ≥3. Dashboard surfaces these — no more silent mutations.

### F. Design tokens (incremental, not big-bang)
New `ThemeExtension<EcoColors>` in `lib/constants/semantic_colors.dart` with **role** tokens (`textPrimary/textSecondary/textTertiary/surface/surfaceAlt/background/accent/onAccent/success/warning/error/outline`) + the **single** category palette (replacing the three disagreeing ones). Initial values map *from* today's de-facto tokens (`signUpTextHeader`→textPrimary, `dashboardEcoTipText`→textSecondary, `startButtonChallengesPage`→accent) so adoption changes zero pixels. Each screen a later phase touches gets migrated in that same PR. Dark-mode *blockers* (invisible text) are hotfixed directly in 3.6.2 without waiting.

---

## Phases

### Phase 0 — Stop the bleeding (backend only, days 1–3) ✅ DONE (.env now untracked as of `85d7d11`; history purge via filter-repo + secret rotation still owed — note a post-rotation Gemini key also landed in history at `0e689e4`)
Close every exploitable hole, zero client-visible change.
1. **Secrets (S1, S6):** rotate Gmail app password, `GEMINI_API_KEY`, GNEWS, Firebase key; `git rm --cached backend/.env`; gitignore `.env` + `firebase-service-account.json`; purge history (`git filter-repo`), force-push.
2. **Rate limiting (S2):** implement real limiters in `backend/src/middlewares/rateLimiter.middleware.js` (global ~300/15m/IP, auth 10/15m, Gemini + upload 5/15m/IP).
3. **Authz lockdown (S3, S5, S10):** unify on `admin.middleware.js` verifyAdmin (delete the `isAdmin`-flag variant at `auth.middleware.js:169`); apply to `POST /api/notifications/test-all` and `/api/challenges/seed-defaults`.
4. **Unauth endpoints (S7):** add Gemini limiter + size cap to `parse-bill` now (auth requirement waits for 3.7.0 since guests use it); require `verifyToken` on `feed/onboarding-post` + `feed/splash` after a 48h log check.
5. **Date validation (S8):** regex + real-calendar + absolute window in `submitDailyLog` and `GET /:date`.
6. **Self-referral (S9):** replace never-true `uid===email` with case-insensitive email compare.
7. **CORS + docs (S12):** restrict CORS to admin origins (mobile sends no Origin); gate `/api-docs` behind a prod env flag.
8. **Neuter `/gamification/update` (S4)** per Design B.
9. **Wire `validateOnboardingData` (S11)** log-only for a week, then enforce.

*Migration:* none. *Verify:* curl matrix for 401/403/429; backdated/garbage dates rejected; self-referral fails; `git log -p | grep -i gemini` empty; Gemini billing flat under scripted load.

### Phase 1 — Trustworthy core (backend only, weeks 1–2) ✅ DONE
One "today," one points path, challenges that work.
1. `day.js` + luxon; tz-aware window; persist submitted `tz` (Design A).
2. `points.service.js` + ledger; rewire all five award sites incl. referral + check-in (Design B); delete dead mint code.
3. Shared `computeStreak`; submit recomputes from log-day IDs; dashboard read becomes read-only + remove duplicate route registration (`onboarding.routes.js:999-1000`, C15); keep daily-log response `gamification`/`streak` blocks byte-compatible.
4. **Challenge fixes** in `challenges.controller.fixed.js` + `challenges.controller.js`: per-day idempotency via `challenge_day_{id}_{day}` (C1); criteria read **v2** `dailyLogData` fields — trips modes, `electricity.ac.hours`, meals (C2, the reason diet/transport/electricity challenges never progress); type from the challenge doc, no lifestyle catch-all (C3); check-in uses `todayFor(user)` (C4); expired challenges marked `status:'expired'` not deleted (C14); completion points via ledger.
5. Mount `validateRequest(schema)` correctly on `PATCH /api/ai-tips/:tipId/read` (C8, one line).
6. Legacy v1 calc keys + missing baseline arg (C12/C13) — minimal patch; code dies at the 3.7.0 forced update.
7. Leaderboard snapshot cron + rollups + composite indexes (Design B).
8. Scheduler hygiene: WriteBatch-per-500 (C10); delete boot full-scan; nightly luxon `notificationTimeUTC` recompute (C11 server half); delete streak deduction, write transparency `events` docs (U8 server half).
9. Surface swallowed failures loudly with a counter (C17).
10. Run `recomputeStreaks.js` + `backfillLedgerBaseline.js`.

*Compat:* all response shapes preserved; visible totals unchanged. *Verify:* unit tests for `day.js`/`computeStreak`/`awardPoints` idempotency; submit-same-date-twice → 1 ledger entry, +1 once, challenge +1 once; check-in-then-log same day → challenge +1 total; 23:30-local/01:30-UTC check-in lands on correct local day; cron dry-run prints planned mutations first.

### Phase 2 — App 3.6.2 "Revival patch" (small release, submitted end of week 2) ✅ DONE, device-tested, committed (`d36e8c3`); store submission pending — see Status
Notifications work for everyone; versioning hygiene that unblocks later phases. Kept tiny for fast review.
1. Contextual permission flow after first log + reworked `notification_permission_page.dart` (Design E, U1).
2. Settings toggle → `requestPermission()` / `openAppSettings()` (U1).
3. `flutter_timezone` real IANA at login + submit + `PUT /api/user/timezone`; delete offset table (C11 client half).
4. `package_info_plus` in `version_service.dart` (C19) — prerequisite for raising minVersion.
5. Route the 7+ hardcoded URLs through `ApiService.baseUrl` (U12, mechanical).
6. Dark-mode blockers only (D2): composer invisible text (`create_post_page_widgets.dart:131-144` + `AppColors.dart:109,115`), darkTheme `inputDecoration` fill, inverted `communityPostContent` mapping (`app_theme.dart:281-283`).
7. Friendly copy at the 9 raw-`$e`/statusCode sites (`comments_page.dart:166,189,288`, etc.).
8. Two funnel fixes: restore survey resume (uncomment `survey_page.dart:2414-18`, U4); guest→Google signup → dashboard not `/survey` when migration succeeded (`register_page_via_google.dart:368`, U5).

*Verify:* fresh install → signup → first log → permission sheet appears once; deny→toggle→OS settings; Europe/Berlin device stores `Europe/Berlin` and staging reminder fires 19:00 local across simulated DST; abandoned survey resumes. **Then raise minVersion to 3.6.2.**

### Phase 3 — Honest numbers (backend, weeks 3–4) ✅ CODE-COMPLETE (see Status: deploy + efFallbacks watch owed)
Build `backend/src/services/carbon/` and rewire all four callers per Design C; delete the ~1050 duplicated lines; add `comparableDaily`/`annualEstimate`/per-category-kg as additive response fields; `methodologyVersion:2` + lazy recompute; country relabel + target-band verdict in API copy fields.
*Verify:* ~10 golden fixtures (Côte d'Ivoire, EV owner, no-bill, heavy-flyer, guest); log a flight → today spikes, baseline unchanged (no double count); +2h AC → electricity visibly rises; fallback counter zero for seeded countries; NaN-occupancy → 200 with clamped value.

### Phase 4 — App 3.7.0 "The daily loop" (weeks 4–6) ✅ CODE-COMPLETE (`c32896b` + `b21b174`; deferred to Phase 6: full EcoColors migration, settings regroup U10, guest/auth result-page structural merge)
Logging under 60s, numbers respond, app looks alive.
1. Daily-log overhaul per Design D; split `daily_log_page.dart` into a widgets dir (U2).
2. Result pages: **kg + %** (not %-only), real empty states (delete fabricated 30.0 at `carbon_footprint_result_page.dart:117-121` and fabricated breakdown at `:1121-1128` + its guest twin), gauge scale `max(2×value,40)` not `/80`, honest country framing, merge guest/auth twin pages (M12/M16 client, D6).
3. Dashboard: pull-to-refresh + error states; **honest chart** — gap missing days (null spots not zeros, `dashboard_page.dart:671-684`), real y-axis labels (`:894-902`), remove min-30 clamp (`:698-701`), headline average from the same series the chart plots (U7).
4. Introduce `EcoColors` and migrate every screen this release touches (Design F).
5. Streak-transparency UI: dashboard event strip reading `users/{uid}/events` (U8 client half).
6. Delete dead files: `track_page.dart`, `about_us_page copy.dart`, unused footer/TOS wiring (U11); regroup settings + destructive styling for Delete Account (U10) if time allows.

*Verify (iOS + Android 13+, light + dark):* same-as-yesterday loop <15s; edit changes number, adds **zero** ledger entries; backfill preserves streak; kill-app-mid-form → draft restores; midnight rollover locks edit + offers backfill; 3-of-7 logged days shows 4 gaps + matching headline. **~1–2 weeks post-release: raise minVersion to 3.7.0, then delete v1 daily-log format, legacy calc, and unauth `parse-bill`.**

### Phase 5 — Make it sticky (backend wk 6–7 + app 3.8.0 wk 7–8) ✅ DONE (`e27c326` + fixes `0e689e4`/`ae12098`/`85d7d11`/`5ec12d7`; deployed + owner-tested 2026-07-31; ships with 3.7.0 as one release)

**Phase 5 deltas:** (a) **Item 6 (survey shortening) was implemented, then REMOVED at owner request** — no quick-finish, no refine mode, no quickComplete flag or dashboard card; only the core-first question reorder was kept (draft keys are `survey_draft_v2_*` to match). (b) Guest signup back-nav fixed (CTAs push, back button falls back to /welcome). (c) Guest survey now sends the chosen country to /calculate (all guests previously fell to the UK fallback — wrong factors + comparison). (d) All Gemini model choices are env vars: `GEMINI_BILL_MODEL` (default gemini-2.5-flash), `GEMINI_MODEL` (challenge gen + photo verify, default gemini-2.5-flash-lite), `GEMINI_TIPS_MODEL` (default gemini-2.0-flash) — owner runs a free-tier (unbilled) key and points these at a high-RPD model. (e) **`backend/.env` finally untracked** (`85d7d11`); each machine owns its own copy; VM recovered via backup → `git reset --hard origin/main` → restore.
Only high-leverage retention items:
1. **Streak-freeze** mechanic + token UI (Design E).
2. **Weekly digest:** Sunday-local job → `users/{uid}/digests/{isoWeek}` (avg vs last week, best day, one insight), idempotent; FCM + in-app card.
3. **Challenge auto-progress surfacing** (post-C2): submit response lists challenges advanced today; client toasts "Your log advanced 2 challenges."
4. **Bill OCR in the daily loop** (U9): "Scan bill" in the electricity section reusing `bill_parser_service.dart` / `bill_upload_widget.dart`, updating the monthly-kWh prior the phase-3 model uses.
5. **Guest dashboard preview** (U3): read-only `/guest-dashboard` (real baseline + sample trend + locked cards) before the signup ask; add to `publicRoutes` in `router.dart`.
6. **Survey shortening** (U4 follow-on): ~8 core questions required, rest "refine later" with defaults + a "Complete your profile" dashboard card.

*Verify:* week-rollover cohort — digest numbers reproducible by hand from ledger+logs; missed day with a freeze keeps streak + shows event; guest funnel retains migrated data and never re-shows the survey.

### Phase 6 — Design system + accessibility (weeks 8–10, rolling 3.8.x) ✅ CODE-COMPLETE (see Status for deltas; ships as 3.8.0)
1. Finish `EcoColors` migration screen-by-screen (community/challenges/survey last).
2. Shared components: `PrimaryButton`, `AppBackButton`, `AppSnackBar` (D6: 6 back-buttons, 12+ CTAs, 35 styleFrom overrides, 197 snackbars); single category palette everywhere.
3. Typography: `fontFamily:'Lexend'` + real TextTheme on ThemeData; drop Manrope/Raleway (~1.2 MB); collapse 22 font sizes to a role ramp (D5).
4. Contrast + hierarchy: inactive nav + consent links (`#9EC794` on `#F5F5F5` ≈1.7:1), inverted light hierarchy (D3); default theme → system.
5. Accessibility: Semantics/semanticLabel on icon buttons; ≥44pt targets (restore IconButton constraints in the daily log); textScaler clamp; replace interactive `GestureDetector`s with real buttons on main flows; retire 8–11px text (D4).

*Verify:* golden screenshots light+dark for top 8 screens; automated contrast check (≥4.5:1 body); VoiceOver/TalkBack smoke on dashboard + daily log; measurable app-size drop.

---

## Guardrails
- **Preserve (already good):** uid-from-token authz (no IDOR), delete-ownership checks, Joi on auth routes, challenge screens' empty/error/refresh states, community skeleton loader, Gemini OCR pipeline, FCM infra, celebration/animation polish, encouraging copy tone.
- Migrations are idempotent scripts in `backend/scripts/`, safe to re-run.
- Keep response *shapes* stable for 3.6.1 until each forced-update; values may change.
- If schedule slips, cut from the tail of phases 5–6 — never from 0–2.

## Critical files
- `backend/src/controllers/dailyLogs.controller.js` — date scheme, upsert/recompute, streak-from-days, ledger wiring
- `backend/src/controllers/gamification.controller.js` — award-path replacement, neutered update, leaderboard snapshot, penalty removal
- `backend/src/controllers/onboarding.controller.js` — the three duplicated calc bodies to collapse into `carbon/`
- `backend/src/controllers/challenges.controller.fixed.js` + `challenges.controller.js` — per-day idempotency, v2 criteria, expiry-not-delete
- `backend/src/services/scheduler.service.js` — tz-correct reminders, nightly sweep, freeze mechanic, batch fixes
- `lib/screens/helper_screens/daily_log_page.dart` — effortless-log overhaul, tz field, permission trigger
- `lib/screens/helper_screens/notification_permission_page.dart` — rework for contextual entry
- `lib/services/token_manager.dart` — replace offset→IANA table with `flutter_timezone`
- `lib/screens/main_screens/dashboard_page.dart` — honest chart, pull-to-refresh, error states
- `lib/constants/semantic_colors.dart` (new) + `lib/core/theme/app_theme.dart` + `lib/constants/AppColors.dart` — role tokens + dark-mode fixes

## New files/deps
- Backend: `luxon`; `src/utils/day.js`, `src/services/points.service.js`, `src/services/carbon/{factors,sanitize,efLookup,baseline,dailyLog}.js`, `scripts/{recomputeStreaks,backfillLedgerBaseline,countryAliases}.js`
- App: `flutter_timezone`, `package_info_plus`; `lib/constants/semantic_colors.dart`, `lib/screens/helper_screens/daily_log/`
