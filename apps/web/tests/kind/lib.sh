# shellcheck shell=bash
# Shared by the real-cluster case scripts.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)
NEW="$ROOT/apps/web/public/kwatch.sh"
LOGS="${LOG_DIR:-/tmp/kind-logs}"
CTX="${KIND_CONTEXT:-kind-kwatch}"
mkdir -p "$LOGS"

FAILS=0
SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"
pass() { printf 'PASS %s\n' "$1"; printf -- '- PASS %s\n' "$1" >>"$SUMMARY"; }
bad() { printf 'FAIL %s\n' "$1"; printf -- '- FAIL %s\n' "$1" >>"$SUMMARY"; FAILS=$((FAILS + 1)); }
check() { local name="$1"; shift; if "$@" >/dev/null 2>&1; then pass "$name"; else bad "$name"; fi; }
eqv() { if [ "$2" = "$3" ]; then pass "$1"; else bad "$1 (got [$2], want [$3])"; fi; }
k() { kubectl --context "$CTX" "$@"; }

drive() { # namespace release installer action [log name]
  local log="$LOGS/${5:-$1-$4}.log"
  KWATCH_NAMESPACE="$1" KWATCH_RELEASE="$2" KWATCH_CONTEXT="$CTX" \
    KWATCH_PLAIN_UI=true KWATCH_NO_TITLE=1 KWATCH_ROLLOUT_TIMEOUT=6m \
    INSTALLER="$3" ACTION="$4" TERM=dumb \
    PATH="$ROOT/apps/web/tests/kind/bin:$PATH" \
    expect -f "$ROOT/apps/web/tests/kind/drive.exp" >"$log" 2>&1
  local rc=$?
  tail -n 40 "$log"
  return $rc
}

ready() { k -n "$1" rollout status "deployment/$2" --timeout=240s; }
