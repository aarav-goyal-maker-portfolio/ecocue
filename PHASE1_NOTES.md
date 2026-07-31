# Phase 1 — Trustworthy core: deploy & verify

Backend-only. No app release needed; all response shapes are preserved for the
live 3.6.1 client. Deploy = pull + install + migrate + restart on the VM.

## What changed (one line each)

- **One "today"** (`src/utils/day.js`, luxon): all date logic is calendar math
  in the user's IANA timezone; submit window is tz-exact for clients that send
  `tz`, `[utcToday-2, utcToday+1]` for 3.6.1 clients.
- **Points ledger** (`src/services/points.service.js`): every point mutation
  is a Firestore transaction with a deterministic key — same-day resubmits,
  check-in + auto-progress double counts, and retried signups can no longer
  mint twice.
- **Streak = f(logged days)** (`src/utils/streak.js`): submit, sweep, and
  dashboard all use `computeStreak` over `dailyLogs` doc IDs.
- **Challenges progress again**: criteria understand both the v2 log format
  and both criteria vocabularies; type comes from the challenge doc; one
  advance per day; expiry marks `status:"expired"` instead of deleting
  (rejoin allowed).
- **No more silent penalties**: the nightly -5/-10 deduction is deleted. An
  hourly sweep resets streaks on the user's local calendar, writes a
  `users/{uid}/events/streak_lost_*` transparency doc, and sends a kind FCM
  for streaks >= 3.
- **Leaderboards**: 15-min cron snapshots into `leaderboards/*`; weekly and
  monthly are honest sums of that period's ledger entries.
- **Reminder times**: DST-correct nightly recompute with luxon; the
  boot-time full-scan migration and its reused-WriteBatch crash are gone.
- **Route fixes**: duplicate `GET /onboarding/dashboard` removed; the
  `PATCH /api/ai-tips/:tipId/read` route no longer hangs forever (broken
  validator); new `PUT /api/user/timezone` for the 3.6.2 app.
- **Failure counters**: swallowed catch blocks increment
  `metrics/failureCounters` so silent breakage is visible.

## Deploy on the VM (in order)

```bash
cd ~/ecocue-ui && git pull
cd backend && npm install            # picks up luxon

# Migrations — dry-run first, review output, then apply
node scripts/recomputeStreaks.js --dry-run
node scripts/recomputeStreaks.js
node scripts/backfillLedgerBaseline.js --dry-run
node scripts/backfillLedgerBaseline.js

pm2 restart ecocue-backend
pm2 logs ecocue-backend --lines 40   # expect the 8 cron jobs listed, no crash loop
```

## Firestore index (one-time)

Weekly/monthly leaderboards use a collection-group query on
`pointsLedger.isoWeek` / `pointsLedger.month`. Until the index exists the cron
falls back to per-user queries (correct, slower) and logs the error — which
includes a **one-click index creation link**. Either click that link twice
(once per field), or deploy `backend/firestore.indexes.json` with the
Firebase CLI (`firebase deploy --only firestore:indexes`).

## Verify after deploy

- Submit a daily log twice for the same date → second response shows
  `pointsDelta: 0`; `users/{uid}/pointsLedger` has exactly one
  `daily_log_{date}` entry.
- Check in to a challenge, then submit a daily log that satisfies it (same
  day) → challenge progress +1 total, one `challenge_day_*` ledger entry.
- `GET /api/gamification/leaderboard?period=weekly` → entries reflect only
  this week's earned points (new users at 0, not their all-time totals).
- PATCH `/api/ai-tips/{id}/read` returns immediately (used to hang).
- `pm2 logs`: hourly "Streak sweep" lines; no `[failure:*]` lines in steady
  state.
- A user whose last log is 2+ local days old gets streak 0 on the dashboard,
  an `events/streak_lost_*` doc, and **unchanged ecoPoints**.
