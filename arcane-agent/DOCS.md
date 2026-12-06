# Arcane Agent — Documentation

## How it works

The Arcane agent connects this Home Assistant host to an [Arcane](https://getarcane.app)
Manager:

- The agent makes an **outbound-only** connection (gRPC with WebSocket fallback) to
  your manager — it opens **no inbound ports** and needs no ingress.
- With `docker_api` enabled, the agent relays the manager's requests to the Docker
  engine of this host, so the manager can manage the Docker daemon of your Home
  Assistant installation.
- After the first successful enrollment, the agent stores its own **encrypted
  identity key** in the app data folder (`/app/data`) and reuses it on every start —
  the enrollment token is only needed once.

## Prerequisites

- Home Assistant Operating System (HAOS) with a running Supervisor.
- A reachable Arcane Manager (default API port `3552`).
- An enrollment token generated in the manager (see below).

## Installation

1. Add this repository: **Settings → Apps & add-ons → Repositories → Add repository**
   and paste `https://github.com/SirUli/home-assistant-app-arcane` (or use the
   install button from the repository README).
2. Install **Arcane Agent**. The first install builds the image on your device — it
   pulls `ghcr.io/getarcaneapp/agent` and can take a few minutes. Every version
   update rebuilds it.
3. Open the app's **Configuration** tab and set the options (see below).
4. **Disable protection mode**: app page → turn **Protection mode** off. This is
   required — the Docker socket is only mounted when protection mode is off.
5. Start the app. Within seconds the agent should show **Online** in the manager's
   **Agents** page.

## Configuration

| Option | Default | Description |
| --- | --- | --- |
| `ARCANE_AGENT_TOKEN` | *(empty)* | **Required — the only mandatory field.** Enrollment token (`arc_etkn_...`) from the manager (see below), or an existing agent API key (`arc_...`). |
| `ARCANE_MANAGER_API_URL` | *(empty)* | Optional — **deprecated**. Override for the manager URL; only needed for older enrollment tokens that do not carry it. Prefer setting `ARCANE_APP_URL` on the manager and generating a new token. |
| `DOCKER_HOST` | `unix:///run/docker.sock` | Optional — keep the default: the Supervisor mounts the host Docker socket at `/run/docker.sock`; the agent's built-in default (`/var/run/docker.sock`) does not exist inside the app. |
| `ARCANE_AGENT_TRANSPORT` | `auto` | Optional — `auto` (gRPC, WebSocket fallback), `websocket`, or `grpc`. |

### Getting an enrollment token

First, make sure your Arcane Manager knows its public URL: set `ARCANE_APP_URL` on
the manager (e.g. `https://manager.example.com` or `http://<manager-host>:3552`) and
restart it. Enrollment tokens generated afterwards **carry the manager URL**, so the
agent needs no URL configuration.

Then in the manager: **Agents → Add Agent → Generate Agent Configuration** — this
produces an enrollment token (`arc_etkn_...`). For multiple hosts:
**Agents → Enrollment Tokens** to create a multi-use token.

> Older tokens do not carry the manager URL — the agent logs a deprecation warning
> for them (`... does not carry the manager URL ...`). Either regenerate the token
> as described above, or — as a deprecated stopgap — set the **Arcane Manager URL**
> option.

## Enrollment & persistence

- The token is exchanged for the agent's own key on first start; the key is stored
  encrypted in the app data (`/app/data`).
- App data is included in Home Assistant backups — restoring a backup keeps the
  enrollment.
- A **single-use token is consumed** by the first successful start. Leaving the
  consumed token in the options is harmless (the agent falls back to its stored key),
  but if the app data is ever lost, you must **generate a new token** — the old one
  is dead.
- Do not delete the app data folder — that forces re-enrollment.

## Protection mode & Docker access

`docker_api` gives the agent access to the Docker socket of the host. The Supervisor
only mounts the socket when **protection mode is off** for this app — hence the
security rating of 1 and the explicit toggle. Without it, the agent starts but cannot
reach Docker (manager actions fail).

## Security

- **Root-equivalent access**: the Arcane Manager can fully control the Docker daemon
  of this host (start/stop any container, mount the filesystem, ...). Only connect
  managers you trust.
- **Security rating 1**: inherent to any Docker-management app — not a defect.
  Everything else is kept minimal: no host networking, no privileged capabilities, no
  devices, no ingress/ports, no access to the Home Assistant or Supervisor APIs,
  AppArmor enabled (default profile).
- **Outbound-only**: the agent never listens on a port; the tunnel is initiated by
  the agent.
- **Token secrecy**: the token is masked in the UI and stored on the device (app
  options + app data). Anyone with admin access to your Home Assistant — or your
  backups — can read it. Rotate by generating a new token in the manager.
- **Encryption in transit**: `http://` manager URLs are unencrypted. Use `https://`
  or agent mTLS (see the [Arcane agent mTLS docs](https://getarcane.app/docs/security/edge-mtls.html))
  across untrusted networks.

## Troubleshooting

- **`WARN ARCANE_AGENT_TOKEN does not carry the manager URL`**: the enrollment token
  is of an older format. Set `ARCANE_APP_URL` on the manager, generate a new token
  and update the option — or, as a deprecated stopgap, fill in the
  `ARCANE_MANAGER_API_URL` option with your manager's URL.
- **"enrollment ... refused" / agent never enrolls**: the token was already used or
  expired — generate a new one and update the option. Check the app logs (the error
  names the manager URL).
- **Agent never goes Online**: the manager is unreachable from the app — verify the
  URL (or the URL carried by the token), firewall rules, and that the manager
  listens on its port (default `3552`). As a test, try
  `ARCANE_AGENT_TRANSPORT: websocket`.
- **Manager shows Online but Docker actions fail**: protection mode is still on, or
  `DOCKER_HOST` was changed from the default. Check the app logs for the socket path
  in use.
- **Re-enrollment loop**: the app data was wiped and the old token is dead —
  regenerate the token.
- **No watchdog**: the agent exposes no TCP/HTTP health endpoint, so the Supervisor
  cannot health-check it. The agent reconnects automatically (~5 s interval) and the
  S6 service supervision restarts it if it crashes.
- **Container self-detection**: upstream recommends `cgroup: host` for precise
  self-detection in the manager; Home Assistant does not offer an equivalent —
  cosmetic only.

## Upstream links

- [Arcane agent docs](https://getarcane.app/docs/remote/agents.html)
- [Environment variables reference](https://getarcane.app/docs/reference/environment-variables.html)
- [Arcane releases](https://github.com/getarcaneapp/arcane/releases)