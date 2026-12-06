#!/command/with-contenv bashio
# shellcheck shell=bash
# ==============================================================================
# Home Assistant App: Arcane Manager
# Maps the app options to the environment variables of the Arcane manager and
# starts the manager.
# ==============================================================================

DATA_DIR="/app/data"
# The default SQLite database (relative to the workdir /app). Its existence
# indicates that the first start already completed the bootstrap.
DATABASE_FILE="${DATA_DIR}/arcane.db"
# The generated encryption key is persisted here (created once, mode 600).
ENCRYPTION_KEY_FILE="${DATA_DIR}/arcane-encryption-key"

# ---------------------------------------------------------------------------
# Encryption key (required in production; encrypts sensitive settings).
# Precedence: app option > persisted key > generated once on the first start.
# ---------------------------------------------------------------------------
encryption_key="$(bashio::config 'ARCANE_ENCRYPTION_KEY')"
if [[ -n "${encryption_key}" ]]; then
  export ARCANE_ENCRYPTION_KEY="${encryption_key}"
  bashio::log.info "Encryption key configured via app option."
elif [[ -f "${ENCRYPTION_KEY_FILE}" ]]; then
  encryption_key="$(cat "${ENCRYPTION_KEY_FILE}")"
  export ARCANE_ENCRYPTION_KEY="${encryption_key}"
  bashio::log.info "Using the stored encryption key."
else
  # First start: generate a 32-byte key with the Arcane binary itself (the
  # upstream install script calls the same command); the shell fallback
  # matches the upstream fallback. Both produce the unprefixed format
  # Arcane expects.
  encryption_key="$(/app/arcane generate secret --format hex 2>/dev/null | sed -n 's/^ARCANE_ENCRYPTION_KEY=//p')"
  if [[ -z "${encryption_key}" ]]; then
    encryption_key="$(head -c 32 /dev/urandom | base64 | tr -d '\n')"
  fi
  if [[ -n "${encryption_key}" ]]; then
    printf '%s' "${encryption_key}" > "${ENCRYPTION_KEY_FILE}"
    chmod 600 "${ENCRYPTION_KEY_FILE}"
    export ARCANE_ENCRYPTION_KEY="${encryption_key}"
    bashio::log.info "Generated a new encryption key and stored it in ${ENCRYPTION_KEY_FILE}."
    bashio::log.warning "The app data (including this key) is required to read the database - keep Home Assistant backups."
  else
    bashio::log.error "Failed to generate an encryption key - the manager will report the missing key below."
  fi
fi

# ---------------------------------------------------------------------------
# Default admin password. Arcane applies it only on the very first start (when
# no users exist yet), so it is generated once and never re-applied: later
# starts neither export nor log it again, even if the password was changed in
# the Arcane UI. The generated value is logged a single time (app logs).
# ---------------------------------------------------------------------------
admin_password="$(bashio::config 'ARCANE_DEFAULT_ADMIN_PASSWORD')"
if [[ -n "${admin_password}" ]]; then
  export ARCANE_DEFAULT_ADMIN_PASSWORD="${admin_password}"
elif [[ ! -e "${DATABASE_FILE}" ]]; then
  # 20 characters: 16 random alphanumeric plus a guaranteed upper-case,
  # lower-case, digit and symbol (Arcane's default password policy requires
  # all four classes and at least 12 characters).
  admin_password="$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 16)Aa1#"
  export ARCANE_DEFAULT_ADMIN_PASSWORD="${admin_password}"
  bashio::log.info "No admin password configured - generated one for the first start."
  bashio::log.info "Initial admin username: arcane"
  bashio::log.info "Generated admin password: ${admin_password}"
  bashio::log.info "Log in with these credentials and change the password after the first login."
fi

# ---------------------------------------------------------------------------
# Public URL (optional but strongly recommended). Enrollment tokens minted
# while it is set carry the manager URL, so agents need no URL configuration.
# An empty value is never exported - the manager falls back to its defaults.
# ---------------------------------------------------------------------------
app_url="$(bashio::config 'ARCANE_APP_URL')"
if [[ -n "${app_url}" ]]; then
  export ARCANE_APP_URL="${app_url}"
  bashio::log.info "Arcane app URL: ${app_url}"
fi

# ---------------------------------------------------------------------------
# Docker daemon socket. The Supervisor mounts the host Docker socket at
# /run/docker.sock (docker_api); the manager's built-in default
# (/var/run/docker.sock) does not exist inside this container. The manager
# drops privileges to a non-root user after startup but joins the socket's
# group, so access works (same mechanism as the Arcane Agent app).
# ---------------------------------------------------------------------------
docker_host="$(bashio::config 'DOCKER_HOST')"
if [[ -n "${docker_host}" ]]; then
  export DOCKER_HOST="${docker_host}"
fi
bashio::log.info "Using Docker host: ${DOCKER_HOST:-<manager default>}"

# ---------------------------------------------------------------------------
# Build workspaces. The upstream default (/builds) is outside the app data map
# and is not pre-created by the upstream image, so create it here - the
# manager chowns an existing builds directory to its runtime user on startup.
# It cannot live under /app/data: Arcane rejects build directories that
# overlap the data directory. Workspaces are ephemeral (not backed up).
# ---------------------------------------------------------------------------
export ARCANE_BUILDS_DIRECTORY="/builds"
mkdir -p /builds

cd /app
exec ./arcane
