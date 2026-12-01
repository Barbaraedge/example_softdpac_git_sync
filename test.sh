#!/bin/sh
# Self-check without Docker: a local repository stands in for the remote one.
set -eu
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
run() { RUN_ONCE=1 GIT_URL="$T/remote" OUT_DIR="$T/out" STATE_DIR="$T/state" sh "$(dirname "$0")/git_sync/sync.sh" >/dev/null; }
commit() { git -C "$T/remote" add -A && git -C "$T/remote" -c user.name=t -c user.email=t@t commit -qm "$1"; }

git init -q -b main "$T/remote"
echo v1 > "$T/remote/tank_v1.zip"; commit v1
run; [ -f "$T/out/tank_v1.zip" ] && [ -f "$T/out/tank_v1.txt" ] || { echo "FAIL: first delivery"; exit 1; }

echo v2 > "$T/remote/tank_v2.zip"; commit v2
run; [ ! -f "$T/out/tank_v2.zip" ] || { echo "FAIL: overwrote a pending package"; exit 1; }

rm "$T/out"/tank_v1.*                      # the runtime applied it
run; [ -f "$T/out/tank_v2.txt" ] || { echo "FAIL: second delivery"; exit 1; }

rm "$T/out"/tank_v2.*
run; [ -z "$(ls "$T/out")" ] || { echo "FAIL: delivered the same package twice"; exit 1; }
echo "OK"
