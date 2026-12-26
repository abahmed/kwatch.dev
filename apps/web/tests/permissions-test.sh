#!/usr/bin/env bash
# Permissions after install/upgrade, version gate, escalation preflight,
# Gatekeeper rules, metrics discovery and Pro wiring kept across an upgrade.
# kubectl and the network are stubs.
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
RELEASE=kwatch NAMESPACE=kwatch SECRETS_ACCESS=true CONFIG_SECRET_NAME=kwatch-config
SESSION_CACHE_DIR=""
OUT="$T/out"; : >"$OUT"
for f in ui_info ui_warn ui_detail ui_success ui_error; do
  eval "$f() { printf '%s\n' \"\$*\" >>\"$OUT\"; }"
done
ui_pause() { :; }

# ---- version gate -----------------------------------------------------------
installed_version() { printf '%s' "$FAKE_VERSION"; }
for v in "v1.5.9:no" "v1.5.0:no" "v1.5.0-rc.2:no" "v1.4.1:no" "v1.6.0-rc.1:yes" "v1.6.0:yes" "v2.0.0:yes" ":yes"; do
  FAKE_VERSION="${v%%:*}"
  pro_version_supported && got=yes || got=no
  eq "gate ${v%%:*} -> ${v##*:}" "$got" "${v##*:}"
done
FAKE_VERSION=v1.5.0; : >"$OUT"
pro_version_gate; rc=$?
eq "gate refuses old version" "$rc" 1
has "gate says update first" "$(cat "$OUT")" "Update kwatch first"
pro_headless_obs 2>/dev/null; eq "headless obs refuses old" "$?" 1
pro_headless_sso 2>/dev/null; eq "headless sso refuses old" "$?" 1

# ---- access list ------------------------------------------------------------
printf '# comment\ngroup\tresource\tverb\tnamespace\tname\trequired\n\tpods\tlist\t\t\ttrue\napps\tdeployments\twatch\t-\t-\ttrue\ncert-manager.io\tcertificates\tlist\t\t\tfalse\n\tsecrets\tget\tkwatch\tkwatch-state-key\ttrue\n' >"$T/access.tsv"
lines=$(perm_access_lines "$T/access.tsv")
eq "access lines parsed" "$(printf '%s\n' "$lines" | wc -l | tr -d ' ')" 4
has "group joined to resource" "$lines" "certificates.cert-manager.io"
has "named line keeps name" "$lines" "kwatch-state-key"

kubectl() {
  if [ "$1 $2" = "auth can-i" ]; then
    case "$4" in certificates.cert-manager.io) echo no ;; *) echo yes ;; esac
    return 0
  fi
  return 1
}
perm_check_list "$T/access.tsv"
eq "missing resource found" "$PERM_MISSING" "certificates.cert-manager.io"
eq "all lines asked" "$PERM_CHECKED" 4
SECRETS_ACCESS=false perm_check_list "$T/access.tsv" >/dev/null
eq "secrets lines skipped without secrets access" "$PERM_CHECKED" 3

# The real catalog: comment, header, non-resource URLs, install namespace.
cp "$ROOT/tests/fixtures/access.tsv" "$T/real.tsv"
real=$(NAMESPACE=apps perm_access_lines "$T/real.tsv")
has "url row is a plain can-i target" "$real" "get	/metrics		"
hasnt "no group suffix on a url" "$real" "/metrics."
hasnt "comment skipped" "$real" "catalog"
hasnt "header skipped" "$real" "verb"
has "install namespace substituted" "$real" "apps"
hasnt "catalog namespace replaced" "$(printf '%s\n' "$real" | awk -F'\t' '$3=="kwatch"')" "get"
has "other namespaces kept" "$real" "kube-system"

# Summary: all pass, missing (headless report), and silent without sources.
release_asset_fetch() { [ "${HAVE_TSV:-1}" = 1 ] || return 2; cp "$T/access.tsv" "$3"; }
kwatch_pod_name() { printf 'kwatch-abc'; }
HEALTH='{"coverage":{"unavailableKinds":[{"kind":"secrets","reason":"permission_denied"},{"kind":"certificates.cert-manager.io","reason":"permission_denied","optional":true},{"kind":"nodes","reason":"cache_sync_failed"}]}}'
kubectl() {
  case "$1 $2" in
    "auth can-i") echo yes ;;
    "get --raw") printf '%s' "$HEALTH_NOW" ;;
    *) return 1 ;;
  esac
}
HEALTH_NOW='{"status":"ok"}'; : >"$OUT"
(exec </dev/null; permissions_summary v1.6.0); has "all pass line" "$(cat "$OUT")" "Permissions: all 4 checks pass"
HEALTH_NOW="$HEALTH"; : >"$OUT"
(exec </dev/null; permissions_summary v1.6.0)
has "health denied kind listed" "$(cat "$OUT")" "Permissions: 1 missing (secrets)"
has "headless names the env var" "$(cat "$OUT")" "KWATCH_FIX_PERMISSIONS=true"
fixed=""
perm_reapply_rbac() { fixed="$1"; return 0; }
: >"$OUT"; (exec </dev/null; KWATCH_FIX_PERMISSIONS=true permissions_summary v1.6.0 && :) ; 
FIXOUT=$(exec </dev/null; KWATCH_FIX_PERMISSIONS=true; export KWATCH_FIX_PERMISSIONS; perm_reapply_rbac() { echo fixed-"$1"; }; permissions_summary v1.6.0; cat "$OUT")
has "headless auto-fix re-applies" "$FIXOUT" "release RBAC re-applied"
HAVE_TSV=0 HEALTH_NOW='{}' ; : >"$OUT"
(exec </dev/null; HAVE_TSV=0 permissions_summary v1.6.0)
eq "silent with no sources" "$(cat "$OUT")" ""

# rbac_documents_only keeps only RBAC.
printf 'kind: Namespace\nmetadata:\n  name: a\n---\nkind: Deployment\n---\napiVersion: v1\nkind: ClusterRole\nrules: []\n---\nkind: RoleBinding\n' >"$T/m.yaml"
docs=$(rbac_documents_only "$T/m.yaml")
has "keeps ClusterRole" "$docs" "kind: ClusterRole"
has "keeps RoleBinding" "$docs" "kind: RoleBinding"
hasnt "drops Deployment" "$docs" "kind: Deployment"
hasnt "drops Namespace" "$docs" "kind: Namespace"

# ---- escalation preflight ---------------------------------------------------
die() { echo "DIE: $*" >>"$OUT"; return 1; }
resolve_access() { case "$1 $2" in "escalate clusterroles") echo "$ESC" ;; "bind clusterroles") echo allowed ;; "* *") echo "$ADMIN" ;; esac; }
ESC=denied ADMIN=denied; : >"$OUT"
(exec </dev/null; rbac_escalation_preflight); eq "escalation blocked" "$?" 1
has "names escalate and bind" "$(cat "$OUT")" '"escalate" and "bind" verbs on clusterroles'
ESC=allowed ADMIN=denied; : >"$OUT"; rbac_escalation_preflight; eq "escalate allowed passes" "$?" 0
ESC=denied ADMIN=allowed; rbac_escalation_preflight; eq "cluster-admin passes" "$?" 0
eq "no output when fine" "$(cat "$OUT")" ""

# ---- Gatekeeper -------------------------------------------------------------
cat >"$T/full.yaml" <<'YAML'
kind: ClusterRole
rules:
  - apiGroups: [""]
    resources: ["pods"]
    verbs: ["list", "watch"]
  - apiGroups: ["constraints.gatekeeper.sh"]
    resources: ["*"]
    verbs: ["get", "list", "watch"]
---
kind: ClusterRoleBinding
YAML
out=$(gatekeeper_rules_extract "$T/full.yaml" kwatch kwatch)
has "gatekeeper rule kept" "$out" "constraints.gatekeeper.sh"
hasnt "other rules dropped" "$out" 'resources: ["pods"]'
has "own ClusterRole named" "$out" "name: kwatch-gatekeeper"
has "bound to the ServiceAccount" "$out" "namespace: kwatch"
printf '%s\n' "$out" | awk '/^kind: ClusterRole$/{print}' | grep -q . && ok "yaml has ClusterRole" || fail "yaml has ClusterRole"

applied=""
resolve_access() { :; }
kubectl() {
  case "$1" in
    get) return 0 ;;
    api-resources) echo k8srequiredlabels.constraints.gatekeeper.sh ;;
    auth) echo no ;;
    apply) applied=yes; return 0 ;;
  esac
}
release_asset_fetch() { [ "${HAVE_FULL:-0}" = 1 ] || return 2; cp "$T/full.yaml" "$3"; }
: >"$OUT"; (exec </dev/null; gatekeeper_rules_offer v1.6.0)
has "gatekeeper skip is reported" "$(cat "$OUT")" "publishes no full-mode rules"
: >"$OUT"
HAVE_FULL=1
kubectl() {
  case "$1" in
    get) return 0 ;;
    api-resources) echo k.constraints.gatekeeper.sh ;;
    auth) echo no ;;
    apply) return 0 ;;
  esac
}
(exec </dev/null; KWATCH_FIX_PERMISSIONS=true gatekeeper_rules_offer v1.6.0)
applied=$(cat "$OUT")
has "gatekeeper rules added headless with the env var" "$applied" "Gatekeeper: read rules added"

# ---- metrics discovery ------------------------------------------------------
kubectl() {
  case "$1" in
    get)
      if [ "$2" = "--raw" ]; then
        case "$3" in
          */services/vmselect-vm:8481/proxy/select/0/prometheus/*) return 0 ;;
          */services/prometheus-server:80/proxy/api/v1/query*) return 0 ;;
          *) return 1 ;;
        esac
      fi
      printf 'monitoring vmselect-vm 8481\nmonitoring prometheus-server 80\nmonitoring prometheus-operated 9090\nlogging loki 3100\n' ;;
  esac
}
found=$(pro_obs_discover)
has "vmselect found" "$found" "metrics|monitoring/vmselect-vm|8481"
has "answering prometheus found" "$found" "monitoring/prometheus-server|80"
hasnt "silent service not found" "$found" "prometheus-operated"
hasnt "silent loki not found" "$found" "loki"

# ---- an upgrade keeps the Pro wiring ----------------------------------------
pro_cfg_fetch() { cp "$T/cfg.yaml" "$1"; }
deployment_name() { printf kwatch; }
kwatch_container_name() { printf kwatch; }
PATCHES="$T/patches"; : >"$PATCHES"
pro_oidc_env_patch() { echo "oidc-$1" >>"$PATCHES"; }
pro_obs_mount_patch() { echo mount >>"$PATCHES"; }
printf 'dashboard:\n  auth:\n    oidc:\n      enabled: true\nobservability:\n  metrics:\n    tokenFile: "/x"\n' >"$T/cfg.yaml"
kubectl() { return 0; }   # Deployment carries no env and no volume after the apply
: >"$OUT"; pro_wiring_restore
has "env patch re-applied" "$(cat "$PATCHES")" "oidc-true"
has "token volume re-applied" "$(cat "$PATCHES")" "mount"
: >"$PATCHES"
kubectl() {
  case "$*" in
    *env*) printf 'KWATCH_DASHBOARD_OIDC_CLIENT_SECRET' ;;
    *volumes*) printf 'config observability-tokens' ;;
  esac
}
pro_wiring_restore
eq "nothing patched when both survive" "$(cat "$PATCHES")" ""
printf 'dashboard:\n  auth:\n    github:\n      enabled: true\n' >"$T/cfg.yaml"
pro_wiring_restore
eq "github secret re-attached" "$(cat "$PATCHES") $PRO_SSO_ENV" "oidc-true KWATCH_DASHBOARD_GITHUB_CLIENT_SECRET"
: >"$PATCHES"
printf 'dashboard:\n  port: 1\n' >"$T/cfg.yaml"; kubectl() { return 0; }
pro_wiring_restore
eq "nothing patched when Pro is not configured" "$(cat "$PATCHES")" ""

if [ "$FAILS" -ne 0 ]; then
  printf '%s test(s) failed\n' "$FAILS" >&2
  exit 1
fi
printf 'all permissions tests passed\n'
