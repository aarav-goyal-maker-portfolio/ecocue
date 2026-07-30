# Security Actions — Phase 0 (owner must do these)

The code-side Phase 0 hardening is done in the working tree (see the git diff).
The items below **cannot be automated** — they need your accounts/consoles and a
destructive history rewrite. Do them in order. Nothing here is committed yet.

---

## 1. Rotate the leaked credentials (do this FIRST, today)

`backend/.env` was committed to git, so every value in it is compromised and
must be rotated — removing the file from history (step 3) does **not** help if
the keys still work. Rotate each, then paste the new values into your local
`backend/.env` (now gitignored) and into your server's environment.

| Secret | Where to rotate |
|---|---|
| `GMAIL_PASS` (Gmail app password) | Google Account → Security → 2-Step Verification → App passwords → delete the old one, create a new one. |
| `GEMINI_API_KEY` | Google AI Studio / Google Cloud console → API keys → delete the leaked key, create a new one. Restrict it to the Generative Language API. |
| `GNEWS_API_KEY` | gnews.io dashboard → regenerate the key. |
| `FIREBASE_API_KEY` | Firebase console → Project settings → General. (This one is a public client identifier, lower risk, but rotate for hygiene and to be safe since it shared a file with the real secrets.) |
| `JWT_SECRET` | Currently the placeholder `your-sup…` and unused by code — set it to a long random value anyway so it's never accidentally relied on. Generate: `openssl rand -hex 32`. |

Also confirm the **Firebase Admin service account** private key was never
committed (it currently isn't) — keep `firebase-service-account.json` out of
git; it's now covered by `.gitignore`.

## 2. Set the two new server environment variables

The hardening added two env vars. Set them on your production server (and in
local `backend/.env` if needed):

```
# Leave unset in production to keep /api-docs disabled. Set to true only in dev.
ENABLE_API_DOCS=false

# Comma-separated browser origins allowed to call the API. The mobile app sends
# no Origin and is always allowed, so this can stay empty unless you add a web
# client or admin panel.
ALLOWED_ORIGINS=
```

## 3. Purge `backend/.env` from git history

`git rm --cached backend/.env` (already staged) stops tracking it going
forward, but the old commits still contain the secrets. After you've committed
the Phase 0 changes, rewrite history to remove the file from every commit.

**This rewrites history and requires a force-push — coordinate if anyone else
has a clone.** Recommended tool: `git filter-repo`.

```bash
# from the repo root, with a clean working tree
pip install git-filter-repo        # if not installed
git filter-repo --path backend/.env --invert-paths
# re-add your remote if filter-repo dropped it, then:
git push origin --force --all
git push origin --force --tags
```

Anyone with an existing clone must re-clone afterward. Consider the keys
compromised regardless — step 1 (rotation) is what actually protects you.

## 4. Deploy the backend

Phase 0 is backend-only, so deploying it does **not** require an app release and
takes effect immediately for all existing users. Deploy after rotating secrets
and setting the env vars. `express-rate-limit@8.0.1` is already installed.

## 5. Verify after deploy

- `POST /api/notifications/test-all` and `POST /api/challenges/seed-defaults`
  return **403** for a normal (non-admin) token.
- `POST /api/gamification/update` no longer changes points (returns the current
  profile, 200).
- A daily-log submit with a garbage or far-past/future date returns **400**.
- Hitting an auth endpoint >20×/15 min from one IP returns **429**.
- `GET /api-docs` is unavailable in production.
- `git log -p | grep -i gemini` (after step 3) returns nothing.

---

*This checklist is safe to commit (it contains no secret values) or delete once
done — your choice.*
