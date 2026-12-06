# Arcane Agent App for Home Assistant

This app provides the agent used by [Arcane](https://getarcane.app) to connect this
Home Assistant host to a remote Arcane Manager instance. It does not provide Arcane
itself — you need a running Arcane Manager.

## How it works

- The agent makes an **outbound-only** connection to your Arcane Manager (gRPC with
  WebSocket fallback). It opens **no inbound ports** and needs no ingress.
- With `docker_api` it relays manager requests to the Docker engine of this host, so
  the manager can manage the Docker daemon of your Home Assistant installation.
- The agent's identity key is stored encrypted in the app data folder (`/app/data`)
  and persists across restarts, updates and backups — the enrollment token is only
  needed once.

## Quick start

1. On your Arcane **Manager**: set `ARCANE_APP_URL` to the manager's public URL
   (e.g. `https://manager.example.com` or `http://<manager-host>:3552`) and restart
   it — enrollment tokens generated afterwards **carry the manager URL**, so the
   agent needs no URL configuration.
2. In the manager: **Agents → Add Agent → Generate Agent Configuration** and copy
   the enrollment token (`arc_etkn_...`).
3. Install this app (the Supervisor builds the image on your device — this can take
   a few minutes).
4. Open the app configuration and paste the token into **Enrollment Token** — the
   only required field.
5. **Disable Protection mode** for the app (required for Docker socket access).
6. Start the app. Within seconds the agent should show **Online** in the manager.

> Using an older enrollment token that does not carry the manager URL (the agent
> logs a deprecation warning)? Set the **Arcane Manager URL** option to your
> manager's URL — or better, regenerate the token as described above.

See [DOCS.md](DOCS.md) for the full documentation (options, security, troubleshooting).

## Security

This app requests `docker_api`, which gives the Arcane Manager **full control of the
Docker daemon on this host (equivalent to root)**. The security rating is therefore
always 1 — this is inherent to the app's purpose, not a defect. Only install it if
you trust your Arcane Manager. Everything else is kept minimal: no host networking,
no privileged capabilities, no devices, no exposed ports, no access to the Home
Assistant or Supervisor APIs.