# Build arguments passed automatically by the Home Assistant Supervisor.
ARG BUILD_VERSION
ARG BUILD_FROM=ghcr.io/home-assistant/base:3.24

# Upstream Arcane manager image (distroless) — source of the static manager binary.
# Arcane tags its images with a leading "v" (e.g. v3.2.1).
FROM ghcr.io/getarcaneapp/manager:v${BUILD_VERSION} AS upstream

# Official Home Assistant app base image (Alpine + S6 overlay + bashio).
FROM ${BUILD_FROM}

# The manager binary is statically linked (CGO_ENABLED=0) and runs on any base.
COPY --from=upstream /app/arcane /app/arcane

# Mirror the environment the upstream image bakes in. ARCANE_IN_CONTAINER is
# not baked into released upstream images — set it explicitly so the manager
# applies its container runtime identity. PUID/PGID are deliberately NOT set:
# the manager then drops to its default non-root user (65532) and joins the
# Docker socket's group — the same mechanism the Arcane Agent app relies on.
ENV ARCANE_ENVIRONMENT=production \
    ARCANE_PORT=3552 \
    ARCANE_IN_CONTAINER=true

WORKDIR /app

# S6 service definition + start script.
COPY rootfs /
