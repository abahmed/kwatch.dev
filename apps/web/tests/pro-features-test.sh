#!/usr/bin/env bash
# Pro features (single sign-on, metrics and logs): the YAML the installer writes,
# input checks and that no secret value reaches config.yaml. kubectl is a stub.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../public/kwatch.sh
source "$ROOT/public/kwatch.sh"
set +e

FAILS=0
ok() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1" >&2; FAILS=$((FAILS + 1)); }
eq() { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1: expected [$3] got [$2]"; fi; }
has() { if grep -Fq -- "$3" <<<"$2"; then ok "$1"; else fail "$1: missing [$3]"; fi; }
hasnt() { if grep -Fq -- "$3" <<<"$2"; then fail "$1: unexpected [$3]"; else ok "$1"; fi; }

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

# ---- input checks -----------------------------------------------------------
pro_valid_url "http://prometheus.monitoring.svc:9090" && ok "http url" || fail "http url"
pro_valid_url "https://loki.example.com/loki" && ok "https url with path" || fail "https url with path"
pro_valid_url "http://user:pw@host:9090" && fail "credentials refused" || ok "credentials refused"
pro_valid_url "ftp://host" && fail "ftp refused" || ok "ftp refused"
pro_valid_url "http://" && fail "empty host refused" || ok "empty host refused"
pro_valid_lifetime 2h && ok "2h ok" || fail "2h ok"
pro_valid_lifetime 15m && ok "15m ok" || fail "15m ok"
pro_valid_lifetime 168h && ok "168h ok" || fail "168h ok"
pro_valid_lifetime 14m && fail "14m refused" || ok "14m refused"
pro_valid_lifetime 169h && fail "169h refused" || ok "169h refused"
pro_valid_lifetime 2d && fail "2d refused" || ok "2d refused"
eq "yaml list" "$(pro_yaml_list 'a.com, b.com ,')" '["a.com", "b.com"]'
eq "yaml list empty" "$(pro_yaml_list '')" '[]'

# ---- block replace ----------------------------------------------------------
printf 'a: 1\nobservability:\n  disabled: true\nz: 2\n' >"$T/c.yaml"
printf 'observability:\n  metrics:\n    url: "http://p:9090"\n' >"$T/b.yaml"
pro_cfg_set "$T/c.yaml" "" observability "$T/b.yaml"
out=$(cat "$T/c.yaml")
has "top-level replaced" "$out" 'url: "http://p:9090"'
hasnt "old block dropped" "$out" 'disabled: true'
has "neighbours kept" "$out" 'z: 2'
pro_cfg_set "$T/c.yaml" "" observability ""
hasnt "top-level removed" "$(cat "$T/c.yaml")" 'observability'
has "removal keeps others" "$(cat "$T/c.yaml")" 'a: 1'

printf 'x: 1\ndashboard:\n  port: 1\n  auth:\n    old: yes\n  other: 3\ny: 2\n' >"$T/d.yaml"
printf '  auth:\n    oidc:\n      enabled: true\n' >"$T/a.yaml"
pro_cfg_set "$T/d.yaml" dashboard auth "$T/a.yaml"
out=$(cat "$T/d.yaml")
has "nested replaced" "$out" '      enabled: true'
hasnt "nested old dropped" "$out" 'old: yes'
has "nested sibling kept" "$out" '  other: 3'
has "parent sibling kept" "$out" 'y: 2'
printf 'x: 1\n' >"$T/e.yaml"
pro_cfg_set "$T/e.yaml" dashboard auth "$T/a.yaml"
has "parent created" "$(cat "$T/e.yaml")" 'dashboard:'
pro_cfg_set "$T/d.yaml" dashboard auth ""
hasnt "nested removed" "$(cat "$T/d.yaml")" 'oidc'
has "nested removal keeps sibling" "$(cat "$T/d.yaml")" '  other: 3'

# ---- generated blocks -------------------------------------------------------
PRO_ALLOW_DOMAINS="example.com" PRO_ALLOW_EMAILS="pat@partner.test" PRO_ALLOW_GROUPS=""
out=$(pro_allow_yaml)
has "allow domains" "$out" 'domains: ["example.com"]'
has "allow emails" "$out" 'emails: ["pat@partner.test"]'
hasnt "no empty groups" "$out" 'groups'
out=$(pro_obs_backend_yaml metrics "http://p:9090" "/prometheus" "team" "tok")
has "backend url" "$out" 'url: "http://p:9090"'
has "backend prefix" "$out" 'pathPrefix: "/prometheus"'
has "backend tenant" "$out" 'tenant: "team"'
has "token by file" "$out" 'tokenFile: "/var/run/secrets/kwatch-observability/metrics-token"'
hasnt "token value never written" "$out" 'tok"'
eq "no url no block" "$(pro_obs_backend_yaml logs '' '' '' tok)" ""

# ---- OIDC flow writes no secret value into config ---------------------------
RELEASE=kwatch NAMESPACE=kwatch
eq "oidc secret name" "$(pro_oidc_secret_name)" kwatch-oidc
eq "obs secret name" "$(pro_obs_secret_name)" kwatch-observability
ask_or_back() {
  case "$1" in
    "Button label") printf 'Example' ;;
    "Client ID") printf 'kwatch' ;;
    "Address people open") printf 'https://kwatch.example.com/' ;;
    "Company domain"*) printf 'example.com' ;;
    "Directory"*) printf 'tenant-1' ;;
    *) printf '' ;;
  esac
}
ask_secret_or_back() { printf 's3cret-value'; }
ask_yes_no() { return 0; }
ui_select() { printf '1'; }  # Microsoft Entra ID
ui_info() { :; }
ui_error() { :; }
DASH_STATE_ADDR=""
PRO_LIFE=""
pro_sso_oidc
out=$(cat "$PRO_SSO_BLOCK")
has "oidc issuer" "$out" 'https://login.microsoftonline.com/tenant-1/v2.0'
has "oidc redirect" "$out" 'redirectURL: "https://kwatch.example.com/auth/oidc/callback"'
hasnt "oidc secret not inline" "$out" 'clientSecret'
hasnt "oidc secret not in config" "$out" 's3cret-value'
eq "oidc secret held for the Secret" "$PRO_OIDC_SECRET" "s3cret-value"
rm -f "$PRO_SSO_BLOCK"

if [ "$FAILS" -ne 0 ]; then
  printf '%s test(s) failed\n' "$FAILS" >&2
  exit 1
fi
printf 'all pro-features tests passed\n'
