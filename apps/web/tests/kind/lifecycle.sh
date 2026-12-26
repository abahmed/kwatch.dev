#!/usr/bin/env bash
# On a cluster without serverTLSBootstrap, run by installer-kind.yml:
#   (1) "Check node stats" only prints the steps and changes nothing
#   (2) install, uninstall, install again: nothing of kwatch is left except what
#       the installer says it keeps, and the neighbours are untouched
set -uo pipefail
# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

NS=kwatch REL=kwatch

# Every object in the cluster, one "resource|namespace|name" line each.
inventory() {
  local resource
  while IFS= read -r resource; do
    k get "$resource" -A --ignore-not-found \
      -o 'go-template={{range .items}}{{.metadata.namespace}}|{{.metadata.name}}{{"\n"}}{{end}}' \
      2>/dev/null | sed "s#^#$resource|#; s/<no value>//"
  done < <(k api-resources --verbs=list -o name 2>/dev/null |
    grep -Ev '^(events(\.events\.k8s\.io)?|endpoints|endpointslices\.discovery\.k8s\.io|nodes|componentstatuses)$') |
    grep -Ev '^leases\.coordination\.k8s\.io\|(kube-node-lease\||kube-system\|apiserver-)' |
    LC_ALL=C sort -u
}

# What may remain after each uninstall, as the installer says it.
ALWAYS="^(namespaces\|\|$NS|serviceaccounts\|$NS\|default|configmaps\|$NS\|kube-root-ca\.crt|customresourcedefinitions[^|]*\|\|kwatchconfigs\.kwatch\.abahmed\.dev|apiservices[^|]*\|\|v[^.|]*\.kwatch\.abahmed\.dev)$"
KEPT="^(kwatchconfigs[^|]*\|$NS\|$REL|persistentvolumeclaims\|$NS\|$REL-data|persistentvolumes\|\|pvc-.*|configmaps\|$NS\|$REL-(deployment-overrides|manager-state)|secrets\|$NS\|($REL-config-backup.*|$REL-(digest|state)-key|$REL-license-instance))$"

left_over() { # allowed-pattern
  LC_ALL=C comm -13 "$LOGS/before.inv" <(inventory) | grep -Ev "$1" || true
}

# Deletion cascades (Pods, the volume) take a while.
nothing_left() { # label allowed-pattern
  local left="" i
  for i in $(seq 1 24); do
    left=$(left_over "$2")
    [ -z "$left" ] && break
    sleep 5
  done
  if [ -z "$left" ]; then pass "$1: nothing else of kwatch is left"
  else bad "$1: left behind"; printf '%s\n' "$left" | tee -a "$SUMMARY"; fi
}

neighbour_state() {
  k -n bystander get deployment,pod,configmap,secret,service \
    -o 'jsonpath={range .items[*]}{.kind}/{.metadata.name} {.metadata.uid} {.metadata.generation} {.metadata.labels} {.data} {.status.containerStatuses[*].restartCount}{"\n"}{end}'
  k get namespace bystander -o 'jsonpath={.metadata.uid} {.metadata.labels} {.metadata.annotations}'
}

untouched() { # label
  eqv "$1: the unrelated namespace and workload are untouched" "$(neighbour_state)" "$NEIGHBOUR"
  local gone
  gone=$(LC_ALL=C comm -23 "$LOGS/before.inv" <(inventory) |
    grep -Ev '^(pods|replicasets\.apps|controllerrevisions\.apps)\|local-path-storage\|' || true)
  eqv "$1: nothing that was there before is gone" "$gone" ""
}

install() { # label log [method]
  METHOD="${3:-1}" drive "$NS" "$REL" "$NEW" install "$2"; local rc=$?
  eqv "$1: installer exit code" "$rc" 0
  check "$1: kwatch is Ready" ready "$NS" "$REL"
}

k create namespace bystander >/dev/null
k -n bystander create deployment neighbour --image=registry.k8s.io/pause:3.10 >/dev/null
k -n bystander create configmap neighbour --from-literal=a=b >/dev/null
k -n bystander create secret generic kwatch-config --from-literal=a=b >/dev/null
k -n bystander rollout status deployment/neighbour --timeout=120s >/dev/null
NEIGHBOUR=$(neighbour_state)
inventory >"$LOGS/before.inv"

echo "## Without serverTLSBootstrap, and the uninstall" >>"$SUMMARY"
install "first install (Helm)" install-1

# ---- node stats on self-signed kubelets -----------------------------------------
node_state() {
  k get nodes -o 'jsonpath={range .items[*]}{.metadata.name} {.metadata.labels} {.spec}{"\n"}{end}'
  k get csr -o 'jsonpath={range .items[*]}{.metadata.name} {.status.conditions[*].type}{"\n"}{end}'
  k get --raw "/api/v1/nodes/$(k get nodes -o 'jsonpath={.items[0].metadata.name}')/proxy/configz"
  k -n "$NS" get deployment "$REL" -o 'jsonpath={.metadata.generation}'
}
STATE=$(node_state)
drive "$NS" "$REL" "$NEW" nodestats nodestats; rc=$?
eqv "node stats: installer exit code" "$rc" 0
check "node stats: names the setting" grep -q 'serverTLSBootstrap: true' "$LOGS/nodestats.log"
check "node stats: gives the restart" grep -q 'systemctl restart kubelet' "$LOGS/nodestats.log"
check "node stats: asks nothing" bash -c "! grep -q 'Approve \[' '$LOGS/nodestats.log'"
eqv "node stats: nothing changed" "$(node_state)" "$STATE"

# ---- keep settings, then install again ------------------------------------------
# What turning on the dashboard creates. Turning it on needs a license, so the
# installer's own functions make the objects here.
dashboard_objects() {
  (
    export KWATCH_NAMESPACE="$NS" KWATCH_RELEASE="$REL"
    # shellcheck source=../../public/kwatch.sh
    source "$NEW"
    set +e
    SELECTED_CONTEXT="$CTX"
    dash_ensure_secret && dash_base_service_apply
  )
}
check "dashboard objects created" dashboard_objects
check "dashboard Service exists" k -n "$NS" get service "$REL-dashboard"

drive "$NS" "$REL" "$NEW" uninstall uninstall-keep; rc=$?
eqv "uninstall: installer exit code" "$rc" 0
check "uninstall: says what it keeps" grep -q 'kwatch workload removed' "$LOGS/uninstall-keep.log"
nothing_left "uninstall" "$ALWAYS|$KEPT"
untouched "uninstall"
install "install again after uninstall" install-2

# ---- remove everything, then install again ---------------------------------------
dashboard_objects >/dev/null 2>&1
drive "$NS" "$REL" "$NEW" purge purge-helm; rc=$?
eqv "remove everything (Helm): installer exit code" "$rc" 0
nothing_left "remove everything (Helm)" "$ALWAYS"
untouched "remove everything (Helm)"

install "install again with manifests" install-3 2
eqv "manifest install" "$(k -n "$NS" get deployment "$REL" -o 'jsonpath={.metadata.labels.app\.kubernetes\.io/managed-by}')" kwatch.sh
drive "$NS" "$REL" "$NEW" purge purge-manifests; rc=$?
eqv "remove everything (manifests): installer exit code" "$rc" 0
nothing_left "remove everything (manifests)" "$ALWAYS"
untouched "remove everything (manifests)"
install "last install" install-4

echo "failures: $FAILS"
[ "$FAILS" -eq 0 ]
