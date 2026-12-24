#!/usr/bin/env bash
# Standby replicas: when the installer turns one on by itself, what it writes
# for the chart, and what it says when it cannot. kubectl and helm are stubs.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../public/kwatch.sh
source "$ROOT/public/kwatch.sh"
set +e

FAILS=0
ok() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1" >&2; FAILS=$((FAILS + 1)); }
eq() { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1: expected [$3] got [$2]"; fi; }
has() { if grep -Fq -- "$3" <<<"$2"; then ok "$1"; else fail "$1: missing [$3] in [$2]"; fi; }

NODES="" COMMUNITY=false METHOD=helm CHART="standby:" SETS=0 APPLIED=""
kubectl() {
  case "$*" in
    *"get nodes"*) printf '%b' "$NODES" ;;
    *"get statefulset"*) printf '%s' "$SETS" ;;
  esac
}
helm() { [ "$1" = show ] && printf '%s\n  replicas: 0\n' "$CHART"; }
license_is_community() { [ "$COMMUNITY" = true ]; }
live_install_method() { printf '%s' "$METHOD"; }
deployment_name() { printf 'kwatch'; }
installed_version() { printf 'v9.9.9'; }
deployment_overrides_read() { :; }
apply_helm_release() { APPLIED="$1 $3 $STANDBY_REPLICAS"; }
TWO='a Ready <none> 1d v1\nb Ready <none> 1d v1\n'

run() { APPLIED=""; standby_after_install >/dev/null 2>&1; }

NODES="$TWO"; run
eq "two nodes and Pro: one standby" "$APPLIED" "v9.9.9 helm 1"
eq "the setting does not leak into later upgrades" "$STANDBY_REPLICAS" ""
NODES='a Ready <none> 1d v1\n'; run
eq "one node: none" "$APPLIED" ""
NODES='a Ready <none> 1d v1\nb NotReady <none> 1d v1\n'; run
eq "second node not ready: none" "$APPLIED" ""
NODES="$TWO"; COMMUNITY=true; run
eq "Community: none" "$APPLIED" ""
has "Community: says why" "$(standby_blocker v9.9.9)" "need Pro"
COMMUNITY=false METHOD=manifests; run
eq "manifest install: none" "$APPLIED" ""
has "manifest install: says why" "$(standby_blocker v9.9.9)" "Switch to Helm"
METHOD=helm CHART="service:"; run
eq "older chart: none" "$APPLIED" ""
has "older chart: says why" "$(standby_blocker v9.9.9)" "Update kwatch"
CHART="standby:" SETS=2; run
eq "already on: left alone" "$APPLIED" ""

T=$(mktemp); trap 'rm -f "$T"' EXIT
STANDBY_REPLICAS=""; helm_write_values "$T" v9.9.9 helm kwatch
grep -q '^standby:' "$T" && fail "an upgrade keeps the standbys as they are" ||
  ok "an upgrade keeps the standbys as they are"
STANDBY_REPLICAS=0; helm_write_values "$T" v9.9.9 helm kwatch
has "off is written" "$(cat "$T")" "  replicas: 0"

[ "$FAILS" -eq 0 ] || { printf '%s failed\n' "$FAILS" >&2; exit 1; }
