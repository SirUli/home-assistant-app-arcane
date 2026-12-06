# Arcane Manager — Documentation

## How it works

The Arcane Manager is the server component of [Arcane](https://getarcane.app). The web
interface, REST API, WebSocket live updates and agent tunnel all run on a **single
port (3552)**:

- The **web UI** is served at the root path (`/`). The app publishes port 3552 as a
  host port and provides an **Open Web UI** button — it does **not** use Home Assistant
  ingress, because the UI expects to be served at the root path.
- The **agent tunnel** (`/api/tunnel/connect`, gRPC with WebSocket fallback) receives
  the outbound connections of the agents on your hosts — the manager is a pure listener
  for agent connections.
- With `docker_api` enabled, the manager also manages the Docker engine of this host
  (its "local" Docker environment).
- All state — the SQLite database (WAL mode), the encryption key, projects and
  activity history — lives in the app data folder (`/app/data`) and is included in
  Home Assistant backups.
- The manager starts as root, then drops to a non-root user after initialization and
  joins the Docker socket's group, so it can access the socket safely.

## Prerequisites

- Home Assistant Operating System (HAOS) with a running Supervisor.
- Port `3552` free on the Home Assistant host (or change it — see Troubleshooting).
- Optionally: your own reverse proxy, if you want to expose the manager beyond your
  LAN (see Security).

## Installation

1. Add this repository: **Settings → Apps & add-ons → Repositories → Add repository**
   and paste `https://github.com/SirUli/home-assistant-app-arcane` (or use the install
   button from the repository README).
2. Install **Arcane Manager**. The first install builds the image on your device — it
   pulls `ghcr.io/getarcaneapp/manager` and can take a few minutes. Every version
   update rebuilds it.
3. Open the app's **Configuration** tab and review the options (see below).
4. **Disable protection mode**: app page → turn **Protection mode** off. This is
   required — the Docker socket is only mounted when protection mode is off.
5. Start the app.

## First run

- On the very first start the app **generates the encryption key** (stored in
  `/app/data/arcane-encryption-key`, mode 600) and a **random admin password**, which
  is **logged once** in the app logs (app page → Logs) — look for the line
  `Generated admin password: ...`.
- Open the manager via the **Open Web UI** button (or `http://<ha-host>:3552`) and log
  in as **`arcane`** with the generated password.
- **Change the password** after the first login — the app supplies the password, so
  there is no forced-change prompt; change it manually in the manager's settings.
- The generated password is logged **only on the first start**. If the logs show
  several "Generated admin password" lines, earlier starts failed before the database
  was created — use the **most recent** one.
- Set the **Arcane App URL** option before generating enrollment tokens (see
  Configuration and Agents below).

> **The encryption key is critical**: losing the app data (including
> `/app/data/arcane-encryption-key`) makes the database unrecoverable. The app data is
> part of every Home Assistant backup — keep your backups safe.

## Configuration

| Option | Default | Description |
| --- | --- | --- |
| `ARCANE_APP_URL` | *(empty)* | Optional but strongly recommended — the public URL of this manager (e.g. `http://<ha-host>:3552` or `https://manager.example.com`). Enrollment tokens generated while it is set **carry the manager URL**, so agents need no URL configuration. Set it **before** generating enrollment tokens. |
| `ARCANE_ENCRYPTION_KEY` | *(empty)* | Optional — encryption key for sensitive settings. Generated on the first start and stored in `/app/data/arcane-encryption-key`; leave empty to use the stored key. Do not change it after the first start — losing the key makes the database unrecoverable. |
| `ARCANE_DEFAULT_ADMIN_PASSWORD` | *(empty)* | Optional — password for the default admin user `arcane`. Generated on the first start and logged once; leave empty to use it. Applied only on the very first start (when no users exist yet). Must be at least 12 characters with an upper-case letter, a lower-case letter, a number and a symbol. |
| `DOCKER_HOST` | `unix:///run/docker.sock` | Optional — keep the default: the Supervisor mounts the host Docker socket at `/run/docker.sock`; the manager's built-in default (`/var/run/docker.sock`) does not exist inside the app. |

Other Arcane environment variables (`TZ`, `ARCANE_LOG_LEVEL`, `ARCANE_ANALYTICS_ENABLED`,
`ARCANE_TRUSTED_PROXIES`, `ARCANE_TLS_*`, ...) are **not exposed as app options** — they
keep their upstream defaults. Anonymous analytics are enabled by default (upstream
default) and can be disabled in the manager's Settings (UI).

## Agents

Agents on your hosts connect **outbound** to this manager — they open no ports on their
side:

1. Make sure the **Arcane App URL** option is set (so enrollment tokens carry the
   manager URL) and restart the app.
2. In the manager: **Agents → Add Agent → Generate Agent Configuration** — this
   produces an enrollment token (`arc_etkn_...`). For multiple hosts:
   **Agents → Enrollment Tokens** to create a multi-use token.
3. Install the **Arcane Agent** app (from this same repository) on this or any other
   host and paste the token into its **Enrollment Token** option.

The agent connects to the URL carried by the token (or `http://<ha-host>:3552`),
prefers gRPC and falls back to WebSocket automatically.

> A **single-use token is consumed** by the first successful connection. Leaving the
> consumed token in the agent's options is harmless, but if the agent's app data is
> ever lost, generate a new token.

## Security

- **Root-equivalent access**: `docker_api` gives the manager full control of the Docker
  daemon of this host (start/stop any container, mount the filesystem, ...). The
  security rating is therefore 1 — inherent to the app's purpose, not a defect. Only
  disable protection mode if you accept this.
- **Published port**: the manager is reachable on `http://<ha-host>:3552` from your LAN
  (and whatever the host's firewall allows). It authenticates with its own login — keep
  the generated admin password safe and change it after the first login.
- **Encryption key secrecy**: the key in `/app/data` encrypts sensitive settings;
  anyone with access to your app data or backups can read it. Protect your backups.
- **Logs**: the generated admin password appears in the app logs on the first start —
  Home Assistant admins can read the logs. Change the password after the first login.
- **Reverse proxy / TLS**: to expose the manager beyond your LAN, put your own reverse
  proxy in front (the UI must be served at the root path; WebSocket upgrades and the
  gRPC tunnel need pass-through — see the upstream reverse-proxy docs). Advanced
  variables like `ARCANE_TRUSTED_PROXIES` (real client IPs behind a proxy) or
  `ARCANE_TLS_CERT_FILE`/`ARCANE_TLS_KEY_FILE` (direct TLS) are upstream environment
  variables that this app does not expose as options — the published-port model on
  your LAN is the supported setup.
- **Minimal elsewhere**: no host networking, no privileged capabilities, no devices, no
  ingress, no access to the Home Assistant or Supervisor APIs, AppArmor enabled
  (default profile).

## Backups

- The app uses a **cold backup**: the Supervisor **stops the app during a Home Assistant
  backup** and starts it afterwards — this keeps the SQLite database (WAL mode)
  consistent. Expect a brief downtime while backups run.
- The app backup contains its **configuration and the `/app/data` folder** (database,
  encryption key, projects) — a restored backup gives you a fully working manager
  including your login.
- The **build workspaces** (`/builds`) are **not** backed up (ephemeral).

## Troubleshooting

- **Port 3552 already in use**: change the host port in the app's **Network** section
  (the Open Web UI button follows the new port); update the **Arcane App URL** option
  to the new URL and regenerate enrollment tokens if needed.
- **Health check**: `curl http://<ha-host>:3552/api/health` returns
  `{"status":"UP"}`. The Supervisor's watchdog checks this endpoint every 2 minutes and
  restarts the app after two consecutive failures.
- **Lost the generated admin password**: use the value from the app logs (first start).
  Advanced: reset it via the Arcane CLI inside the app container (requires the
  Terminal & SSH app; the CLI reset is gated by `ARCANE_ALLOW_CLI_PASSWORD_RESET=true`,
  which is not an app option — see the upstream docs), or wipe the app data and start
  over.
- **Several "Generated admin password" lines in the logs**: earlier starts failed before
  the database was created — use the **most recent** password.
- **Docker actions fail**: protection mode is still on, or `DOCKER_HOST` was changed
  from the default. Check the app logs for the socket path in use.
- **Agents never go Online**: the manager is unreachable from the agent — verify the
  URL (or the URL carried by the token), firewall rules, and that port 3552 is
  reachable. As a test, set `ARCANE_AGENT_TRANSPORT: websocket` on the agent.
- **Database unrecoverable after data loss**: the encryption key lived in `/app/data` —
  restore a backup that contains it, or wipe the app data and start over (all manager
  settings are lost).

## Upstream links

- [Arcane website](https://getarcane.app)
- [Environment variables reference](https://getarcane.app/docs/reference/environment-variables.html)
- [Reverse proxy docs](https://getarcane.app/docs/networking/reverse-proxy.html)
- [Agent docs](https://getarcane.app/docs/remote/agents.html)
- [Arcane releases](https://github.com/getarcaneapp/arcane/releases)

Arcane — Copyright (c) 2025, Kyle Mendell — BSD-3-Clause. This app packages the
unmodified upstream binary.
