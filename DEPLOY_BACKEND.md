# Deploying the EcoCue backend on Google Cloud (free, always-on)

Standing the backend back up after the old ByteSphere host disappeared. Target:
a **free `e2-micro` VM** in **`us-central1`** (co-located with your US Firestore),
in the **same GCP project as Firebase** (`ecocue-eb2d3`), with free HTTPS.

Everything here stays inside Google Cloud's Always Free limits **except** it uses
DuckDNS for a free hostname. No recurring cost.

---

## Part A — Create the VM (in the GCP Console)

Go to **Compute Engine → VM instances → Create instance**, in project
**`ecocue-eb2d3`** (top-left project picker — must be the same project as your
Firebase so the server sits next to your data).

Settings — the ones in **bold** must be exact to stay free:

- Name: `ecocue-backend`
- **Region: `us-central1` (Iowa)** · Zone: any (e.g. `us-central1-a`)
- **Series: `E2`** · **Machine type: `e2-micro`** (0.25–2 vCPU, 1 GB) — *only this one is free*
- Boot disk → Change:
  - Image: **Ubuntu 22.04 LTS**
  - **Boot disk type: `Standard persistent disk`** ← the default is "Balanced", which is **not** free. Change it.
  - **Size: `30` GB** (max that's free)
- Firewall: **check "Allow HTTP traffic" and "Allow HTTPS traffic"**
- Create.

Then make the IP permanent so DuckDNS never breaks:
**VPC network → IP addresses →** find this VM's external IP → **Promote to static**
(free while attached to a running VM). Note that **public IP**.

> Free-tier guardrail: keep it to this **one** e2-micro, Standard disk ≤30 GB, in
> us-central1. Then set a safety net: **Billing → Budgets & alerts → Create budget →
> $1**, email alert. You won't hit it, but it catches mistakes.

SSH in with the **"SSH" button** next to the instance (opens a browser terminal as
your user with sudo — no local key setup needed). Run everything below there.

---

## Part B — Prepare the server

```bash
# System + Node 20 LTS + git
sudo apt-get update && sudo apt-get upgrade -y
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs git

# 1 GB RAM is tight — add 2 GB swap so npm install / Node never OOM
sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile
sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

## Part C — Get the code

```bash
cd ~
git clone https://github.com/AGdxb/ecocue-ui.git
# Username: AGdxb   |   Password: your GitHub PAT (not your account password)
cd ecocue-ui/backend
npm install
```

## Part D — Secrets & config

**1. `.env`** — recreate it from your local copy (`backend/.env` on your Mac):

```bash
nano ~/ecocue-ui/backend/.env      # paste your .env contents, save with Ctrl-O, Ctrl-X
```

> ⚠️ Some keys may have been **ByteSphere's** and could be dead now. Your **core
> features (login, carbon calc, logging) only need Firebase**, so they'll work
> regardless. But check/replace these with your own if email or AI features fail:
> `GMAIL_USER`/`GMAIL_PASS` (verification emails), `GEMINI_API_KEY` (bill scan / AI
> tips), `GNEWS_API_KEY` (climate news). Also update **`FRONTEND_URL`** to the new
> backend URL (Part E) so email links point to the live server.

**2. Firebase Admin key** — the old one died with the VPS, so generate a fresh one:
Firebase Console → **Project settings → Service accounts → Generate new private
key** → downloads a JSON. On the server:

```bash
nano ~/ecocue-ui/backend/src/config/firebase-service-account.json   # paste the JSON, save
```

(This path is what `src/config/firebase.js` loads, and it's git-ignored so it
never gets committed.)

## Part E — Free hostname + HTTPS

Your app calls `https://`, so you need a real cert. Free route: **DuckDNS + Caddy**.

1. Go to **duckdns.org**, sign in, create a subdomain (e.g. `ecocue-api` →
   `ecocue-api.duckdns.org`), and set its IP to your VM's **static public IP**.
   That subdomain is your **new backend URL**.

2. Install Caddy (auto-provisions a free Let's Encrypt cert):

```bash
sudo apt install -y debian-keyring debian-archive-keyring apt-transport-https curl
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | sudo gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | sudo tee /etc/apt/sources.list.d/caddy-stable.list
sudo apt update && sudo apt install -y caddy
```

3. Point Caddy at the Node app (which listens on `127.0.0.1:5000`):

```bash
sudo nano /etc/caddy/Caddyfile
```

Replace the contents with (use your actual DuckDNS domain):

```
ecocue-api.duckdns.org {
    reverse_proxy 127.0.0.1:5000
}
```

```bash
sudo systemctl reload caddy      # gets the HTTPS cert automatically
```

## Part F — Run it 24/7 with pm2

```bash
sudo npm install -g pm2
cd ~/ecocue-ui/backend
pm2 start src/index.js --name ecocue-backend
pm2 save
pm2 startup      # copy-paste and run the sudo command it prints (survives reboots)
```

Useful later: `pm2 list` (what's running), `pm2 logs ecocue-backend` (live output),
`pm2 restart ecocue-backend` (after a `git pull`).

## Part G — Verify

```bash
# on the VM:
pm2 logs ecocue-backend --lines 30      # look for "Firebase Admin initialized successfully", no crash loop

# from anywhere (your Mac):
curl "https://ecocue-api.duckdns.org/api/app-version?platform=ios"
# → expect JSON like {"success":true,"minVersion":"3.6.1",...}
```

If that returns JSON over HTTPS, the backend is live.

---

## Part H — Point the app at it (I'll do this part)

Once your new URL responds, tell me the domain and I'll:
1. Centralize the ~44 hardcoded `bckn.bytespheredigital.com` references in `lib/`
   into one constant and switch it to your new URL.
2. You rebuild (`flutter build`) and resubmit to the stores.

Then the app is fully back online — on infrastructure you own, with the Phase 0
security hardening already in the code.
