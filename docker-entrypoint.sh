#!/bin/sh
set -eu

# The app resolves zen-direct/wireproxy/wgcf inside $LOG_DIR/assets and checks
# them against the release sha256sums. Seed baked copies on first start so a
# fresh volume does not have to download them; on later starts the existing
# files are kept and the app may still refresh them from the release.
LOG_DIR="${LOG_DIR:-/data/.zen}"
PORT="${PORT:-8080}"
export LOG_DIR PORT
mkdir -p "$LOG_DIR/assets"

if [ -d /opt/zen-assets ]; then
    for b in zen-direct wireproxy wgcf; do
        if [ ! -s "$LOG_DIR/assets/$b" ] && [ -s "/opt/zen-assets/$b" ]; then
            cp -f "/opt/zen-assets/$b" "$LOG_DIR/assets/$b"
        fi
        [ -f "$LOG_DIR/assets/$b" ] && chmod 0755 "$LOG_DIR/assets/$b" || true
    done
fi

exec "$@"
