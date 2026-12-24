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

# ---- Google and GitHub ------------------------------------------------------
ui_select() { printf '0'; }  # Google
pro_sso_oidc 2>/dev/null
out=$(cat "$PRO_SSO_BLOCK")
has "google issuer" "$out" 'issuer: "https://accounts.google.com"'
has "google checks the workspace domain" "$out" 'hostedDomain: "example.com"'
rm -f "$PRO_SSO_BLOCK"

installed_version() { printf 'v1.6.0-rc.2'; }
pro_sso_github && fail "older kwatch refused" || ok "older kwatch refused"
installed_version() { printf ''; }
pro_sso_github && fail "unknown version refused" || ok "unknown version refused"
installed_version() { printf 'v1.6.0-rc.3'; }
ask_or_back() {
  case "$1" in
    "Address people open") printf 'https://kwatch.example.com/' ;;
    "GitHub organization"*) printf 'https://github.com/acme/' ;;
    "Client ID") printf 'Iv23example' ;;
    "Teams"*) printf 'Platform, acme/sre' ;;
    *) printf '' ;;
  esac
}
shown=$(pro_sso_github 2>&1; cat "$PRO_SSO_BLOCK"; rm -f "$PRO_SSO_BLOCK")
has "github link" "$shown" 'https://github.com/organizations/acme/settings/apps/new?name=kwatch-acme&url=https%3A%2F%2Fkwatch.example.com&callback_urls[]=https%3A%2F%2Fkwatch.example.com%2Fauth%2Fgithub%2Fcallback'
has "github redirect" "$shown" 'redirectURL: "https://kwatch.example.com/auth/github/callback"'
has "github teams" "$shown" 'groups: ["acme/platform", "acme/sre"]'
hasnt "github secret not shown or written" "$shown" 's3cret-value'
eq "whole organization" "$(pro_github_groups acme '')" acme
pro_github_groups acme 'bad team' >/dev/null && fail "bad team refused" || ok "bad team refused"

# ---- without questions ------------------------------------------------------
ui_error() { :; }
ui_detail() { :; }
export KWATCH_SSO=oidc KWATCH_SSO_ISSUER=https://idp.example.com KWATCH_SSO_CLIENT_ID=kwatch \
  KWATCH_SSO_CLIENT_SECRET=hunter2 KWATCH_SSO_ADDRESS=https://kwatch.example.com/ \
  KWATCH_SSO_ALLOW_DOMAINS=Example.com KWATCH_SSO_SESSION=2h KWATCH_SSO_PASSWORD=off
pro_headless_sso_build; rc=$?
eq "headless oidc builds" "$rc" 0
out=$(cat "$PRO_SSO_BLOCK")
has "headless issuer" "$out" 'issuer: "https://idp.example.com"'
has "headless redirect" "$out" 'redirectURL: "https://kwatch.example.com/auth/oidc/callback"'
has "headless domain lowered" "$out" 'domains: ["example.com"]'
has "headless password off" "$out" 'enabled: false'
has "headless session" "$out" 'sessionLifetime: 2h'
hasnt "headless secret not in config" "$out" 'hunter2'
eq "headless secret held" "$PRO_OIDC_SECRET" hunter2
rm -f "$PRO_SSO_BLOCK"
KWATCH_SSO_ALLOW_DOMAINS="" pro_headless_sso_build && fail "no allow rule refused" || ok "no allow rule refused"
KWATCH_SSO_ISSUER=http://idp pro_headless_sso_build && fail "http issuer refused" || ok "http issuer refused"
KWATCH_SSO_SESSION=5m pro_headless_sso_build && fail "short session refused" || ok "short session refused"
KWATCH_SSO=bogus pro_headless_sso_build && fail "unknown method refused" || ok "unknown method refused"
KWATCH_SSO=github KWATCH_SSO_ALLOW_DOMAINS="" KWATCH_SSO_ALLOW_GROUPS=acme pro_headless_sso_build
out=$(cat "$PRO_SSO_BLOCK"); rm -f "$PRO_SSO_BLOCK"
has "headless github" "$out" 'github:'
has "headless github group" "$out" 'groups: ["acme"]'
eq "headless github secret variable" "$PRO_SSO_ENV" KWATCH_DASHBOARD_GITHUB_CLIENT_SECRET
KWATCH_SSO=password pro_headless_sso_build; eq "password removes" "${PRO_SSO_BLOCK:-}" ""
KWATCH_SSO=proxy KWATCH_SSO_PROXY=alb KWATCH_SSO_ARN=bad KWATCH_SSO_REGION=eu-west-1 \
  pro_headless_sso_build && fail "bad ARN refused" || ok "bad ARN refused"
KWATCH_SSO=proxy KWATCH_SSO_PROXY=cloudflare KWATCH_SSO_TEAM=t.cloudflareaccess.com \
  pro_headless_sso_build && fail "assertion needs audience" || ok "assertion needs audience"
KWATCH_SSO=proxy KWATCH_SSO_PROXY=cloudflare KWATCH_SSO_TEAM=t.cloudflareaccess.com KWATCH_SSO_AUDIENCE=aud \
  pro_headless_sso_build
out=$(cat "$PRO_SSO_BLOCK")
has "headless cloudflare jwks" "$out" 'jwksURL: "https://t.cloudflareaccess.com/cdn-cgi/access/certs"'
has "headless audience" "$out" 'audience: "aud"'
rm -f "$PRO_SSO_BLOCK"
unset KWATCH_SSO KWATCH_SSO_PROXY KWATCH_SSO_TEAM KWATCH_SSO_AUDIENCE

KWATCH_OBS_METRICS_URL=http://p:9090 KWATCH_OBS_METRICS_PATH_PREFIX=/prometheus KWATCH_OBS_METRICS_TOKEN=tok \
  pro_headless_obs_backend METRICS
eq "headless obs url" "$PRO_OBS_METRICS_URL" http://p:9090
eq "headless obs prefix" "$PRO_OBS_METRICS_PREFIX" /prometheus
eq "headless obs token held" "$PRO_OBS_METRICS_TOKEN" tok
KWATCH_OBS_LOGS_URL=http://u:p@l pro_headless_obs_backend LOGS && fail "credentials url refused" || ok "credentials url refused"
KWATCH_OBS_LOGS_URL=http://l KWATCH_OBS_LOGS_PATH_PREFIX=loki pro_headless_obs_backend LOGS && fail "prefix needs slash" || ok "prefix needs slash"
unset KWATCH_OBS_LOGS_URL KWATCH_OBS_LOGS_PATH_PREFIX
pro_headless_obs_backend LOGS; eq "empty backend stays discovery" "$PRO_OBS_LOGS_URL" ""

if [ "$FAILS" -ne 0 ]; then
  printf '%s test(s) failed\n' "$FAILS" >&2
  exit 1
fi
printf 'all pro-features tests passed\n'
