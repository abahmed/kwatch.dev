#!/usr/bin/env bash
# Uninstall says kwatch is removed only when it is, and a Cloudflare token
# never reaches a command line. kubectl, helm and curl are stubs.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../public/kwatch.sh
source "$ROOT/public/kwatch.sh"
set +e

FAILS=0
ok() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1" >&2; FAILS=$((FAILS + 1)); }
has() { if grep -Fq -- "$3" <<<"$2"; then ok "$1"; else fail "$1: missing [$3]"; fi; }
hasnt() { if grep -Fq -- "$3" <<<"$2"; then fail "$1: unexpected [$3]"; else ok "$1"; fi; }

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
RELEASE=kwatch NAMESPACE=kwatch CONFIG_SECRET_NAME=kwatch-config
SESSION_CACHE_DIR=""
OUT="$T/out"
for f in ui_info ui_warn ui_detail ui_success ui_error ui_heading; do
  eval "$f() { printf '%s\n' \"\$*\" >>\"$OUT\"; }"
done
ui_select() { printf 0; }
ask() { printf uninstall; }
check_access() { :; }
adopt_existing_config_secret() { :; }
invalidate_deployment_name() { :; }
clear_managed_namespace_labels() { :; }
license_release_before_uninstall() { echo license >>"$OUT"; }
license_delete_after_uninstall() { :; }
deployment_name() { printf kwatch; }
delete_owned() { echo "deleted $2" >>"$OUT"; }
live_install_method() { printf '%s' "$METHOD"; }
kubectl() {
  case "$*" in
    *managed-by*) printf kwatch.sh ;;
    *"delete secret"*) echo "deleted secret" >>"$OUT" ;;
  esac
}
helm() {
  case "$1" in
    status) [ "$HELM_STATUS" = 0 ] || echo "Error: release: not found" >&2; return "$HELM_STATUS" ;;
    uninstall) [ "$HELM_UNINSTALL" = 0 ] || echo "Error: forbidden" >&2; return "$HELM_UNINSTALL" ;;
  esac
}
run() { : >"$OUT"; uninstall_flow; cat "$OUT"; }

HELM_STATUS=0 HELM_UNINSTALL=0

METHOD=manifests
got=$(run)
has "manifests: workload deleted" "$got" "deleted deployment"
has "manifests: reported removed" "$got" "kwatch workload removed"

METHOD=helm
got=$(run)
has "helm: reported removed" "$got" "kwatch workload removed"

have_helm() { return 1; }
got=$(run)
has "no helm: says why" "$got" "helm is not on PATH"
hasnt "no helm: not reported removed" "$got" "workload removed"
hasnt "no helm: nothing deleted" "$got" "deleted"
hasnt "no helm: license kept" "$got" "license"
have_helm() { return 0; }

HELM_STATUS=1
got=$(run)
has "no release: names the other tool" "$got" "Argo CD"
hasnt "no release: nothing deleted" "$got" "deleted"
HELM_STATUS=0

HELM_UNINSTALL=1
got=$(run)
has "helm fails: says so" "$got" "helm uninstall failed: Error: forbidden"
hasnt "helm fails: configuration kept" "$got" "deleted secret"
hasnt "helm fails: not reported removed" "$got" "workload removed"

# ---- Cloudflare token --------------------------------------------------------
curl() {
  printf '%s\n' "$*" >"$T/args"
  while [ $# -gt 0 ]; do
    if [ "$1" = -K ]; then cat "$2" >"$T/config"; fi
    shift
  done
}
dash_cloudflare example-token -X POST https://example.test
hasnt "token is not an argument" "$(cat "$T/args")" "example-token"
has "token is sent" "$(cat "$T/config")" 'header = "Authorization: Bearer example-token"'

if grep -Eq 'curl .*Authorization: Bearer \$' "$ROOT/public/kwatch.sh"; then
  fail "a curl call has a token on its command line"
else
  ok "no curl call has a token on its command line"
fi

[ "$FAILS" -eq 0 ] || { printf '%s failed\n' "$FAILS" >&2; exit 1; }
echo "PASS: uninstall"
