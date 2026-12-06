# Build arguments passed automatically by the Home Assistant Supervisor.
ARG BUILD_VERSION
ARG BUILD_FROM=ghcr.io/home-assistant/base:3.24

# Upstream Arcane agent image (distroless) — source of the static agent binary.
# Arcane tags its images with a leading "v" (e.g. v3.2.1).
FROM ghcr.io/getarcaneapp/agent:v${BUILD_VERSION} AS upstream

# Official Home Assistant app base image (Alpine + S6 overlay + bashio).
FROM ${BUILD_FROM}

# The agent binary is statically linked (CGO_ENABLED=0) and runs on any base.
COPY --from=upstream /app/arcane-agent /app/arcane-agent

# Mirror the environment the upstream image bakes in (agent mode + container).
ENV ARCANE_AGENT=true \
    ARCANE_ENVIRONMENT=production \
    ARCANE_IN_CONTAINER=true

WORKDIR /app

# S6 service definition + start script.
COPY rootfs /