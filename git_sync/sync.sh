#!/bin/sh
# Watches a git repository and drops the newest SoftdPAC package into the Integration volume.
set -eu

: "${GIT_URL:?Set GIT_URL to the repository that holds your exported packages}"
BRANCH=${GIT_BRANCH:-main}
SUBDIR=${GIT_PATH:-.}
INTERVAL=${POLL_SECONDS:-60}
OUT=${OUT_DIR:-/integration}
STATE=${STATE_DIR:-/state}
REPO=$STATE/repo

log() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) [git-sync] $*"; }

# Private repositories: the token is read from the environment, never written to disk.
if [ -n "${GIT_TOKEN:-}" ]; then
  git config --global credential.helper \
    '!f() { echo "username=${GIT_USER:-x-access-token}"; echo "password=${GIT_TOKEN}"; }; f'
fi

fetch() {
  if [ -d "$REPO/.git" ]; then
    git -C "$REPO" fetch -q --depth 1 origin "$BRANCH" && git -C "$REPO" reset -q --hard FETCH_HEAD
  else
    git clone -q --depth 1 --branch "$BRANCH" "$GIT_URL" "$REPO"
  fi
}

sync_once() {
  fetch || { log "cannot reach $GIT_URL, will retry"; return 0; }

  # The package to deliver is the last .zip by name, so put a version or a date in the file name.
  zip=$(cd "$REPO" && git ls-files -- "$SUBDIR" | grep '\.zip$' | sort | tail -n 1)
  [ -n "$zip" ] || { log "no .zip under '$SUBDIR' on $BRANCH"; return 0; }

  id="$zip $(git -C "$REPO" rev-parse "HEAD:$zip")"
  [ "$id" != "$(cat "$STATE/delivered" 2>/dev/null || true)" ] || return 0

  # The runtime deletes the pair once applied: never overwrite a package it has not taken yet.
  if ls "$OUT"/*.zip >/dev/null 2>&1; then log "previous package still pending, waiting"; return 0; fi

  name=$(basename "$zip" .zip)
  cp "$REPO/$zip" "$OUT/$name.zip.part"
  mv "$OUT/$name.zip.part" "$OUT/$name.zip"
  : > "$OUT/$name.txt"            # lock file last: tells the runtime the zip is complete
  echo "$id" > "$STATE/delivered"
  log "delivered $name.zip ($(git -C "$REPO" rev-parse --short HEAD))"
}

mkdir -p "$OUT" "$STATE"
log "watching $GIT_URL ($BRANCH, path '$SUBDIR') every ${INTERVAL}s"
while :; do
  sync_once
  [ -z "${RUN_ONCE:-}" ] || exit 0
  sleep "$INTERVAL"
done
