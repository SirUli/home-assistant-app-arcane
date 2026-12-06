#!/command/with-contenv bashio
# shellcheck shell=bash
# ==============================================================================
# Home Assistant App: Arcane Agent
# Maps the app options to the environment variables of the Arcane agent and
# starts the agent.
# ==============================================================================

# Enrollment token (arc_etkn_...) or an existing agent API key (arc_...).
# Required for the first start; the agent stores its own encrypted key in
# /app/data afterwards, so the token is only needed once.
token="$(bashio::config 'ARCANE_AGENT_TOKEN')"
if [[ -n "${token}" ]]; then
  export ARCANE_AGENT_TOKEN="${token}"
  bashio::log.info "Enrollment token configured."
else
  bashio::log.warning "No enrollment token configured - set it in the app options."
fi

# Optional override: current enrollment tokens already carry the manager URL.
# An empty value is never exported - the agent must fall back to the URL
# carried by the enrollment token.
manager_url="$(bashio::config 'ARCANE_MANAGER_API_URL')"
if [[ -n "${manager_url}" ]]; then
  export ARCANE_MANAGER_API_URL="${manager_url}"
  bashio::log.info "Manager URL override: ${manager_url}"
fi

# Transport for the outbound tunnel to the manager.
transport="$(bashio::config 'ARCANE_AGENT_TRANSPORT')"
if [[ -n "${transport}" ]]; then
  export ARCANE_AGENT_TRANSPORT="${transport}"
fi

# Docker daemon socket. The Supervisor mounts the host Docker socket at
# /run/docker.sock (docker_api); the agent's built-in default
# (/var/run/docker.sock) does not exist inside this container.
docker_host="$(bashio::config 'DOCKER_HOST')"
if [[ -n "${docker_host}" ]]; then
  export DOCKER_HOST="${docker_host}"
fi
bashio::log.info "Using Docker host: ${DOCKER_HOST:-<agent default>}"

cd /app
exec ./arcane-agent