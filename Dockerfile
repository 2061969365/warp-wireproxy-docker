# syntax=docker/dockerfile:1.7
#
# warp-wireproxy — zen-node single-file deployment
# Builds a self-contained linux/amd64 image with the runtime binaries baked in
# (zen-direct, wgcf, wireproxy) fetched from the zen-node-assets release.

ARG ASSETS_BASE_URL=https://github.com/2061969365/zen-node-assets/releases/download/v2026.12.02

FROM node:22-bookworm-slim AS assets
ARG ASSETS_BASE_URL
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /assets
RUN set -eux; \
    curl -fsSL "$ASSETS_BASE_URL/sha256sums.txt" -o sha256sums.raw; \
    tr -d '\r' < sha256sums.raw > sha256sums.txt; \
    for b in zen-direct wireproxy wgcf; do \
      curl -fsSL "$ASSETS_BASE_URL/$b" -o "$b"; \
    done; \
    grep -E ' (zen-direct|wireproxy|wgcf)$' sha256sums.txt > checksums.txt; \
    sha256sum -c checksums.txt; \
    chmod 0755 zen-direct wireproxy wgcf

FROM node:22-bookworm-slim
ARG ASSETS_BASE_URL
ENV NODE_ENV=production \
    PORT=8080 \
    LOG_DIR=/data/.zen \
    ASSETS_BASE_URL=${ASSETS_BASE_URL}
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates tini \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY index.js /app/index.js
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
COPY --from=assets /assets/zen-direct /assets/wireproxy /assets/wgcf /opt/zen-assets/

RUN chmod 0755 /usr/local/bin/docker-entrypoint.sh \
    && mkdir -p /data/.zen/assets \
    && chown -R node:node /data

USER node
EXPOSE 8080
VOLUME ["/data"]

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
    CMD node -e "fetch('http://127.0.0.1:'+(process.env.PORT||8080)+'/healthz').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/docker-entrypoint.sh"]
CMD ["node", "/app/index.js"]
