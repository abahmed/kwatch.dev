#!/usr/bin/env bash
# Install method, cluster sizing, NetworkPolicy, alert destination and what an
# existing v1.5.0 manifest install keeps across an upgrade. kubectl and helm
# are stubs.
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
RELEASE=kwatch NAMESPACE=kwatch CONFIG_SECRET_NAME=kwatch SECRETS_ACCESS=true
SESSION_CACHE_DIR=""
STORAGE_MODE=pvc STORAGE_SIZE=2Gi STORAGE_CLASS=""
OUT="$T/out"; : >"$OUT"
for f in ui_info ui_warn ui_detail ui_success ui_error; do
  eval "$f() { printf '%s\n' \"\$*\" >>\"$OUT\"; }"
done
ui_interactive() { return 1; }
CHOICE=0
ui_select() { printf '%s' "$CHOICE"; }

# Fake cluster state, read by the kubectl stub.
FAKE_MANAGER="" FAKE_PODS=10 FAKE_PODS_FAIL=0 FAKE_LIVE_LIMIT=512Mi
FAKE_NETPOL=0 FAKE_WORKLOADS="" FAKE_CONFIG="" FAKE_OVERRIDES=""
kubectl() {
  local args="$*"
  case "$args" in
    *"jsonpath={.metadata.labels.app\\.kubernetes\\.io/managed-by}"*) printf '%s' "$FAKE_MANAGER" ;;
    "get pods -A --no-headers")
      [ "$FAKE_PODS_FAIL" = 0 ] || return 1
      local i=0
      while [ "$i" -lt "$FAKE_PODS" ]; do printf 'p%s Running\n' "$i"; i=$((i + 1)); done ;;
    "get nodes --no-headers") printf 'n1\nn2\nn3\n' ;;
    *"resources.limits.memory"*) printf '%s' "$FAKE_LIVE_LIMIT" ;;
    *"get networkpolicy"*) [ "$FAKE_NETPOL" = 1 ] ;;
    "get daemonsets,deployments -A"*) [ -n "$FAKE_WORKLOADS" ] || return 1; printf '%s\n' "$FAKE_WORKLOADS" ;;
    *"get pvc"*"storageClassName"*) printf 'gp3' ;;
    *"get pvc"*"requests.storage"*) printf '10Gi' ;;
    *"get secret"*"config"*) printf '%s' "$FAKE_CONFIG" ;;
    *) return 0 ;;
  esac
}

# ---- install method ---------------------------------------------------------
FAKE_MANAGER=Helm; eq "helm label -> helm" "$(live_install_method kwatch)" helm
FAKE_MANAGER=kwatch.sh; eq "kwatch.sh label -> manifests" "$(live_install_method kwatch)" manifests
FAKE_MANAGER=""; eq "no label (v1.5.0 era) -> manifests" "$(live_install_method kwatch)" manifests
eq "no deployment -> manifests" "$(live_install_method "")" manifests

REAL_CHART_PUBLISHED=$(declare -f chart_published)
have_helm() { return 0; }
PUBLISHED=yes
chart_published() { [ "$PUBLISHED" = yes ]; }
FAKE_MANAGER=kwatch.sh; INSTALL_METHOD=""; : >"$OUT"
resolve_install_method kwatch
eq "existing manifest install is never switched" "$INSTALL_METHOD" manifests
eq "no prompt for an existing install" "$(cat "$OUT")" ""
FAKE_MANAGER=Helm; INSTALL_METHOD=""
resolve_install_method kwatch
eq "existing helm install stays helm" "$INSTALL_METHOD" helm
have_helm() { return 1; }
INSTALL_METHOD=""; LAST_COMMAND_ERROR=""
resolve_install_method kwatch; rc=$?
eq "helm install without helm fails" "$rc" 1
has "says helm is needed" "$LAST_COMMAND_ERROR" "helm is not on PATH"
INSTALL_METHOD=""; : >"$OUT"
resolve_install_method ""
eq "fresh install without helm -> manifests" "$INSTALL_METHOD" manifests
eq "fresh install without helm: no prompt" "$(cat "$OUT")" ""
have_helm() { return 0; }
INSTALL_METHOD=""; CHOICE=0; : >"$OUT"
resolve_install_method ""
eq "fresh install, helm chosen" "$INSTALL_METHOD" helm
has "echo for helm" "$(cat "$OUT")" "📦 Installing with Helm."
INSTALL_METHOD=""; CHOICE=1; : >"$OUT"
resolve_install_method ""
eq "fresh install, manifests chosen" "$INSTALL_METHOD" manifests
has "echo for manifests" "$(cat "$OUT")" "📦 Installing with kubectl manifests."

# ---- the chart must be published for the release ---------------------------------
PUBLISHED=no; FAKE_MANAGER=""; INSTALL_METHOD=""; : >"$OUT"
resolve_install_method "" v1.6.0
eq "fresh install, chart not published -> manifests" "$INSTALL_METHOD" manifests
eq "fresh install, chart not published: no prompt, no error" "$(cat "$OUT")" ""
FAKE_MANAGER=Helm; INSTALL_METHOD=""; LAST_COMMAND_ERROR=""
resolve_install_method kwatch v1.6.0; rc=$?
eq "helm upgrade, chart not published -> stop" "$rc" 1
has "names the version" "$LAST_COMMAND_ERROR" "kwatch chart 1.6.0 is not published"
has "says nothing was changed" "$LAST_COMMAND_ERROR" "Nothing was changed."
PUBLISHED=yes; INSTALL_METHOD=""; LAST_COMMAND_ERROR=""
resolve_install_method kwatch v1.5.0
eq "helm upgrade, chart published" "$INSTALL_METHOD" helm
eval "$REAL_CHART_PUBLISHED"
chart_index() { printf 'entries:\n  kwatch:\n  - appVersion: v1.5.0\n    version: 1.5.0\n  - version: "1.4.1"\n'; }
CHART_PUBLISHED_CACHE=""
chart_published v1.5.0; eq "index lists 1.5.0" "$?" 0
chart_published 1.4.1; eq "index lists quoted 1.4.1" "$?" 0
chart_published v1.6.0; eq "index lacks 1.6.0" "$?" 1
chart_published v1.5; eq "prefix is not a match" "$?" 1
chart_index() { return 1; }
CHART_PUBLISHED_CACHE=""
chart_published v1.5.0; eq "unreachable index -> not published" "$?" 1
have_helm() { return 0; }
chart_published() { return 0; }

# ---- sizing tiers -----------------------------------------------------------
for t in "1:512Mi" "3000:512Mi" "3001:768Mi" "8000:768Mi" "8001:1Gi" "15000:1Gi" \
  "15001:1.5Gi" "30000:1.5Gi" "30001:2Gi"; do
  eq "tier for ${t%%:*} pods" "$(size_tier_for_pods "${t%%:*}")" "${t##*:}"
done
eq "half of 768Mi" "$(half_memory 768Mi)" 384Mi
eq "half of 1.5Gi" "$(half_memory 1.5Gi)" 768Mi

DEPLOYMENT_OVERRIDES=""; FAKE_PODS=5000; : >"$OUT"
plan_memory_sizing ""
has "fresh install sizing line" "$(cat "$OUT")" "📏 Found 5000 pods on 3 nodes. Memory limit set to 768Mi."
eq "fresh install records limit and request" "$DEPLOYMENT_OVERRIDES" "limits.memory=768Mi;requests.memory=384Mi"
eq "fresh install marks the record" "$SIZING_RECORD" true
DEPLOYMENT_OVERRIDES=""; FAKE_PODS=31000; : >"$OUT"
plan_memory_sizing ""
has "over 30k warns" "$(cat "$OUT")" "⚠️ Clusters this large can need more than 2Gi. If kwatch restarts, raise the limit under \"Edit settings\"."
DEPLOYMENT_OVERRIDES=""; FAKE_PODS=20; FAKE_PODS_FAIL=1; : >"$OUT"
plan_memory_sizing ""
has "count failure line" "$(cat "$OUT")" "ℹ️ Cannot count pods; using the default memory limit of 512Mi."
eq "count failure records nothing" "$DEPLOYMENT_OVERRIDES" ""
FAKE_PODS_FAIL=0

# ---- a v1.5.0 manifest install upgraded with this installer -------------------
# Small cluster, shipped 512Mi limit, no override: nothing changes.
DEPLOYMENT_OVERRIDES=""; FAKE_PODS=100; FAKE_LIVE_LIMIT=512Mi
plan_memory_sizing kwatch
eq "v1.5.0 small cluster: limit untouched" "$DEPLOYMENT_OVERRIDES" ""
eq "v1.5.0 small cluster: nothing to record" "$SIZING_RECORD" false
# Hand-set override above the tier is never lowered; other overrides stay.
DEPLOYMENT_OVERRIDES="limits.memory=4Gi;requests.cpu=200m;nodeSelector=kubernetes.io/os=linux"
FAKE_PODS=100
plan_memory_sizing kwatch
eq "hand-set limit kept" "$DEPLOYMENT_OVERRIDES" "limits.memory=4Gi;requests.cpu=200m;nodeSelector=kubernetes.io/os=linux"
# A lower hand-set limit on a small cluster stays as the user wrote it.
DEPLOYMENT_OVERRIDES="limits.memory=256Mi"
plan_memory_sizing kwatch
eq "lower hand-set limit stays on small cluster" "$DEPLOYMENT_OVERRIDES" "limits.memory=256Mi"
# A cluster that has grown raises the limit, keeping the explicit request.
DEPLOYMENT_OVERRIDES="requests.memory=200Mi;requests.cpu=200m"; FAKE_PODS=9000; FAKE_LIVE_LIMIT=512Mi
plan_memory_sizing kwatch
has "grown cluster raises limit" "$DEPLOYMENT_OVERRIDES" "limits.memory=1Gi"
has "explicit request kept" "$DEPLOYMENT_OVERRIDES" "requests.memory=200Mi"
has "other override kept" "$DEPLOYMENT_OVERRIDES" "requests.cpu=200m"
# A live limit edited by hand, above the tier, is carried over, not reverted.
DEPLOYMENT_OVERRIDES=""; FAKE_PODS=100; FAKE_LIVE_LIMIT=3Gi
plan_memory_sizing kwatch
eq "live hand edit above tier: no revert needed" "$SIZING_RECORD" false

# NetworkPolicy: an install keeps what it has.
FAKE_NETPOL=1; NETPOL_DECISION=""; plan_network_policy kwatch
eq "existing policy is kept" "$NETPOL_DECISION" on
FAKE_NETPOL=0; plan_network_policy kwatch
eq "opted-out install stays without" "$NETPOL_DECISION" off

# Helm values for the switch carry the settings across.
DEPLOYMENT_OVERRIDES="limits.memory=1Gi;requests.memory=512Mi;nodeSelector=disk=ssd"
NETPOL_DECISION=on
helm_write_values "$T/v.yaml" v1.5.0 manifests kwatch
v=$(cat "$T/v.yaml")
has "values: secret kept by name" "$v" 'configSecretName: "kwatch"'
has "values: same version" "$v" 'tag: "v1.5.0"'
has "values: limit" "$v" 'memory: "1Gi"'
has "values: node selector" "$v" 'disk: "ssd"'
has "values: policy on" "$v" "enabled: true"
has "values: claim size from the live PVC" "$v" 'size: "10Gi"'
has "values: claim class from the live PVC" "$v" 'storageClass: "gp3"'
has "values: crd stays with the installer" "$v" "install: false"
NETPOL_DECISION=off
helm_write_values "$T/v2.yaml" v1.5.0 helm kwatch
hasnt "helm upgrade does not rewrite storage" "$(cat "$T/v2.yaml")" "persistence"

# CNI detection.
FAKE_WORKLOADS=$'cilium\ncoredns'; eq "cilium enforces" "$(cni_enforces_networkpolicy)" yes
FAKE_WORKLOADS=$'calico-node\ncoredns'; eq "calico enforces" "$(cni_enforces_networkpolicy)" yes
FAKE_WORKLOADS=$'anetd\ncoredns'; eq "gke dataplane v2 enforces" "$(cni_enforces_networkpolicy)" yes
FAKE_WORKLOADS=$'kindnet\ncoredns'; eq "kindnet does not" "$(cni_enforces_networkpolicy)" no
FAKE_WORKLOADS=$'coredns'; eq "unrecognised plugin is unknown" "$(cni_enforces_networkpolicy)" unknown
FAKE_WORKLOADS=""; eq "denied listing is unknown" "$(cni_enforces_networkpolicy)" unknown
FAKE_WORKLOADS=$'cilium'; CHOICE=1; NETPOL_DECISION=""; : >"$OUT"
plan_network_policy ""
eq "enforcing, declined" "$NETPOL_DECISION" off
has "declined line" "$NETPOL_ANNOUNCE" "ℹ️ No rules added. Allow kwatch's egress to the API server and your alert destinations:"
CHOICE=0; plan_network_policy ""
eq "enforcing, accepted" "$NETPOL_DECISION" on
FAKE_WORKLOADS=$'flannel'; plan_network_policy ""
has "non-enforcing info" "$NETPOL_ANNOUNCE" "does not enforce NetworkPolicy"
FAKE_WORKLOADS=$'mystery'; plan_network_policy ""
has "unknown info" "$NETPOL_ANNOUNCE" "Cannot tell if NetworkPolicy is enforced"

# ---- alert destination -------------------------------------------------------
FAKE_CONFIG=""
configured_alert_providers() { printf '%s' "$FAKE_PROVIDERS"; }
FAKE_PROVIDERS=""
: >"$OUT"; alert_destination_step
has "non-interactive: warning" "$(cat "$OUT")" "⚠️ No alert destination is set. kwatch is watching, but no alert will reach you."
has "non-interactive: how to add" "$(cat "$OUT")" 'choose "Edit notification providers".'
ui_interactive() { return 0; }
UI_BOLD="" UI_BRAND="" UI_RESET=""
CHOICE=1; : >"$OUT"; alert_destination_step 2>/dev/null
has "Later prints the warning" "$(cat "$OUT")" "no alert will reach you."
CHOICE=0; : >"$OUT"
require_catalog_for() { return 0; }
configure_alert_flow() { :; }
alert_destination_step 2>/dev/null
has "Add now with nothing saved still warns" "$(cat "$OUT")" "no alert will reach you."
configure_alert_flow() { FAKE_PROVIDERS=slack; }
: >"$OUT"; FAKE_PROVIDERS=""; alert_destination_step 2>/dev/null
hasnt "destination added: no warning" "$(cat "$OUT")" "no alert will reach you."
FAKE_PROVIDERS=slack; : >"$OUT"; alert_destination_step 2>/dev/null
eq "configured install: silent" "$(cat "$OUT")" ""
ui_interactive() { return 1; }

# Test alert report.
workload_selector() { printf 'app=kwatch'; }
select_workload_pod() { printf 'kwatch-abc'; }
redact_stream() { cat; }
TA_FAIL=0
kubectl() {
  case "$*" in
    *'--provider ?'*) printf 'slack\n' ;;
    *test-alert*)
      if [ "$TA_FAIL" = 1 ]; then printf 'sending\n401 unauthorized\n'; return 1; fi
      printf 'sent\n' ;;
  esac
}
: >"$OUT"; test_alert_report
has "sending line" "$(cat "$OUT")" "📨 Sending a test alert to slack..."
has "sent line" "$(cat "$OUT")" "✅ Test alert sent to slack. Check the channel."
TA_FAIL=1; : >"$OUT"; test_alert_report
has "failed line carries the provider's reason" "$(cat "$OUT")" '⚠️ Test alert to slack failed: 401 unauthorized. Fix the setting under "Edit notification providers" and run the test again.'

# Storage listing denied: ask, do not assume.
resolve_access() { printf denied; }
storage_class_exists() { return 0; }
STORAGE_MODE=""; CHOICE=1; : >"$OUT"
choose_storage_mode ""
eq "denied listing asks, emptyDir picked" "$STORAGE_MODE" emptydir
hasnt "denied listing no longer assumes" "$(cat "$OUT")" "assuming the cluster has a default"
eq "no hint when the class list was unreadable" "$STORAGE_HINT" false

if [ "$FAILS" -ne 0 ]; then
  printf '%s test(s) failed\n' "$FAILS" >&2
  exit 1
fi
printf 'all install first-run tests passed\n'
