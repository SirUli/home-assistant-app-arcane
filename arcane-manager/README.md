# Arcane Manager App for Home Assistant

This app provides the [Arcane](https://getarcane.app) Manager — the web interface,
REST API and agent tunnel that manage your Docker environment. With `docker_api` it
also manages the Docker engine of this Home Assistant host.

## How it works

- A **single port (3552)** serves everything: the web UI, the REST API, WebSocket live
  updates and the agent tunnel. The app publishes it as a host port and offers an
  **Open Web UI** button — the UI is served at the root path, so the app does not use
  Home Assistant ingress.
- Agents on other hosts dial **out** to the manager (gRPC with WebSocket fallback)
  using an enrollment token — the manager itself is a pure listener for agent
  connections.
- With `docker_api` the manager also manages the Docker engine of this host.
- All state (SQLite database, encryption key, projects) lives in the app data folder
  (`/app/data`) and is included in Home Assistant backups — the app is stopped during
  backups to keep the database consistent.

## Quick start

1. Install this app (the Supervisor builds the image on your device — this can take a
   few minutes).
2. **Disable Protection mode** for the app (required for Docker access).
3. Start the app and open its **Logs**: the generated admin password is logged once.
4. Open the manager (via the **Open Web UI** button or `http://<ha-host>:3552`), log
   in as `arcane` with the generated password — then **change the password**.
5. Set the **Arcane App URL** option (e.g. `http://<ha-host>:3552`) and restart the
   app — enrollment tokens generated afterwards carry the manager URL.
6. Generate an enrollment token (**Agents → Add Agent**) and install the **Arcane
   Agent** app on this or any other host with it.

See [DOCS.md](DOCS.md) for the full documentation (options, security, troubleshooting).

## Security

This app requests `docker_api`, which gives the manager **full control of the Docker
daemon on this host (equivalent to root)**. The security rating is therefore always 1
— this is inherent to the app's purpose, not a defect. The manager's web interface is
reachable on the published port (LAN) and authenticates with its own login — keep the
generated admin password safe and change it after the first login. Everything else is
kept minimal: no host networking, no privileged capabilities, no devices, no access to
the Home Assistant or Supervisor APIs.
