#!/usr/bin/env bash
# Real-cluster cases for the installer, run by .github/workflows/installer-kind.yml
# on one Kind cluster against the published chart and release manifests.
#   (a) fresh install, Helm chosen        (b) v1.5.0 manifest install upgraded
#   (c) Switch to Helm                    (d) helm uninstall keeps the CRD
#   (e) no alert destination warning
# then, each on a fresh cluster of its own:
#   lifecycle.sh     node stats without serverTLSBootstrap, and the uninstall
#   certificates.sh  node certificates with serverTLSBootstrap
set -uo pipefail

# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
LIVE="${RUNNER_TEMP:-/tmp}/kwatch-live.sh"
# The "old" installer is pinned to the last one that installs plain manifests.
# origin/main now installs through Helm, so using it would make (b) and (c)
# start from a Helm install instead of a manifest install.
OLD_INSTALLER_COMMIT=dce84ddd60d124c92283216335aaae3a53b2be87
git -C "$ROOT" show "$OLD_INSTALLER_COMMIT:apps/web/public/kwatch.sh" >"$LIVE"

uid() { k -n "$1" get pvc "$2-data" -o 'jsonpath={.metadata.uid}'; }
config_secret() { k -n "$1" get deployment "$2" -o 'jsonpath={.spec.template.spec.volumes[?(@.name=="config-volume")].secret.secretName}'; }
secret_hash() { k -n "$1" get secret "$(config_secret "$1" "$2")" -o 'jsonpath={.data}' | sha256sum | cut -d' ' -f1; }
manager() { k -n "$1" get deployment "$2" -o 'jsonpath={.metadata.labels.app\.kubernetes\.io/managed-by}'; }

# A throwaway Pod that mounts the state claim to write or read a marker.
marker() { # namespace release write|read
  local ns="$1" rel="$2" mode="$3" pod="marker-$3-$RANDOM" out
  k -n "$ns" apply -f - >/dev/null <<YAML
apiVersion: v1
kind: Pod
metadata: { name: $pod }
spec:
  restartPolicy: Never
  securityContext: { runAsNonRoot: true, runAsUser: 1000, fsGroup: 1000, seccompProfile: { type: RuntimeDefault } }
  containers:
  - name: m
    image: busybox:1.36
    securityContext: { allowPrivilegeEscalation: false, capabilities: { drop: ["ALL"] } }
    command: ["sh","-c","if [ $mode = write ]; then echo kept-by-test > /d/marker.txt; else cat /d/marker.txt; fi"]
    volumeMounts: [{ name: d, mountPath: /d }]
  volumes: [{ name: d, persistentVolumeClaim: { claimName: $rel-data } }]
YAML
  k -n "$ns" wait --for=jsonpath='{.status.phase}'=Succeeded "pod/$pod" --timeout=120s >/dev/null 2>&1
  out=$(k -n "$ns" logs "$pod" 2>/dev/null)
  k -n "$ns" delete pod "$pod" --wait=false >/dev/null 2>&1
  printf '%s' "$out"
}

# v1.5.0 keeps its state in ConfigMaps, so it has no claim of its own. Create the
# one a later release (and the chart) uses, so that keeping it can be checked.
state_claim() { # namespace release
  k -n "$1" apply -f - >/dev/null <<YAML
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: $2-data, namespace: $1 }
spec:
  accessModes: [ReadWriteOnce]
  resources: { requests: { storage: 2Gi } }
YAML
}

old_install() { # namespace release  (pinned pre-Helm installer, v1.5.0 stable)
  drive "$1" "$2" "$LIVE" install || { bad "$1: live installer install exited non-zero"; return 1; }
  ready "$1" "$2" >/dev/null 2>&1 || { bad "$1: v1.5.0 install did not become Ready"; return 1; }
}

# ---- (a) fresh install with the Helm choice -------------------------------------
echo "## (a) fresh install, Helm" >>"$SUMMARY"
drive kwa kwa "$NEW" install; rc=$?
eqv "(a) installer exit code" "$rc" 0
eqv "(a) managed by Helm" "$(manager kwa kwa)" Helm
check "(a) helm release deployed" bash -c "helm --kube-context $CTX -n kwa status kwa | grep -q 'STATUS: deployed'"
check "(a) pod Ready" ready kwa kwa
check "(a) sizing recorded" bash -c "kubectl --context $CTX -n kwa get deployment kwa -o jsonpath='{.metadata.annotations.kwatch\.sh/deployment-overrides}' | grep -q 'limits.memory=512Mi'"
# ---- (e) the no-destination warning (same run) ----------------------------------
echo "## (e) no alert destination" >>"$SUMMARY"
check "(e) warning printed" grep -q 'No alert destination is set. kwatch is watching, but no alert will reach you.' "$LOGS/kwa-install.log"
check "(e) how to add printed" grep -q 'choose "Edit notification providers"' "$LOGS/kwa-install.log"

# ---- (b) v1.5.0 manifest install, then the new installer ------------------------
echo "## (b) v1.5.0 manifest install upgraded" >>"$SUMMARY"
if old_install kwb kwb; then
  eqv "(b) starts as v1.5.0" "$(k -n kwb get deployment kwb -o 'jsonpath={.spec.template.spec.containers[0].image}')" "ghcr.io/abahmed/kwatch:v1.5.0"
  state_claim kwb kwb
  marker kwb kwb write >/dev/null
  k -n kwb annotate deployment kwb 'kwatch.sh/deployment-overrides=limits.memory=768Mi;requests.cpu=200m' --overwrite >/dev/null
  PVC_UID=$(uid kwb kwb); SEC_HASH=$(secret_hash kwb kwb)
  NP_UID=$(k -n kwb get networkpolicy kwb -o 'jsonpath={.metadata.uid}' 2>/dev/null)
  drive kwb kwb "$NEW" upgrade; rc=$?
  eqv "(b) upgrade exit code" "$rc" 0
  check "(b) installer reports the upgrade" grep -q "kwatch upgraded successfully" "$LOGS/kwb-upgrade.log"
  check "(b) pod Ready" ready kwb kwb
  eqv "(b) still a manifest install" "$(manager kwb kwb)" kwatch.sh
  eqv "(b) PVC unchanged" "$(uid kwb kwb)" "$PVC_UID"
  eqv "(b) marker still in the data volume" "$(marker kwb kwb read)" kept-by-test
  eqv "(b) config Secret unchanged" "$(secret_hash kwb kwb)" "$SEC_HASH"
  eqv "(b) limit kept" "$(k -n kwb get deployment kwb -o 'jsonpath={.spec.template.spec.containers[0].resources.limits.memory}')" 768Mi
  eqv "(b) cpu request kept" "$(k -n kwb get deployment kwb -o 'jsonpath={.spec.template.spec.containers[0].resources.requests.cpu}')" 200m
  check "(b) overrides annotation kept" bash -c "kubectl --context $CTX -n kwb get deployment kwb -o jsonpath='{.metadata.annotations.kwatch\.sh/deployment-overrides}' | grep -q 'limits.memory=768Mi'"
  eqv "(b) NetworkPolicy kept" "$(k -n kwb get networkpolicy kwb -o 'jsonpath={.metadata.uid}' 2>/dev/null)" "$NP_UID"
  check "(b) upgraded past v1.5.0" bash -c "! kubectl --context $CTX -n kwb get deployment kwb -o jsonpath='{.spec.template.spec.containers[0].image}' | grep -q ':v1.5.0\$'"
fi

# ---- (c) Switch to Helm on a v1.5.0 manifest install ---------------------------
echo "## (c) Switch to Helm" >>"$SUMMARY"
if old_install kwc kwc; then
  state_claim kwc kwc
  marker kwc kwc write >/dev/null
  # The license wiring the installer makes: Secret, env reference and marker.
  k -n kwc create secret generic kwc-license --from-literal=license-key=KW1-ci-test >/dev/null
  k -n kwc patch deployment kwc --type strategic -p '{"spec":{"template":{"spec":{"containers":[{"name":"kwc","env":[{"name":"KWATCH_LICENSE_KEY","valueFrom":{"secretKeyRef":{"name":"kwc-license","key":"license-key","optional":true}}}]}]}}}}' >/dev/null
  k -n kwc annotate deployment kwc 'kwatch.sh/deployment-overrides=license=1' --overwrite >/dev/null
  ready kwc kwc >/dev/null 2>&1
  PVC_UID=$(uid kwc kwc); SEC_HASH=$(secret_hash kwc kwc)
  check "(c) old ClusterRole exists before" k get clusterrole kwc
  drive kwc kwc "$NEW" switch; rc=$?
  eqv "(c) switch exit code" "$rc" 0
  check "(c) installer reports the switch" grep -q "kwatch is now managed by Helm" "$LOGS/kwc-switch.log"
  eqv "(c) managed by Helm" "$(manager kwc kwc)" Helm
  check "(c) pod Ready" ready kwc kwc
  eqv "(c) PVC unchanged" "$(uid kwc kwc)" "$PVC_UID"
  eqv "(c) marker still in the data volume" "$(marker kwc kwc read)" kept-by-test
  eqv "(c) config Secret unchanged" "$(secret_hash kwc kwc)" "$SEC_HASH"
  check "(c) old ClusterRole removed" bash -c "! kubectl --context $CTX get clusterrole kwc"
  check "(c) license env still on the Deployment" bash -c "kubectl --context $CTX -n kwc get deployment kwc -o jsonpath='{.spec.template.spec.containers[0].env[*].name}' | grep -q KWATCH_LICENSE_KEY"
  check "(c) license Secret kept" k -n kwc get secret kwc-license

  # ---- (d) helm uninstall keeps the CRD and KwatchConfig ------------------------
  echo "## (d) helm uninstall" >>"$SUMMARY"
  helm --kube-context "$CTX" -n kwc uninstall kwc >/dev/null 2>&1
  check "(d) CRD survives" k get crd kwatchconfigs.kwatch.abahmed.dev
  check "(d) KwatchConfig survives" k -n kwc get kwatchconfig kwc
  check "(d) state claim survives" k -n kwc get pvc kwc-data
fi

# ---- stub tests of what the cases below rely on ----------------------------------
for unit in uninstall-test.sh kubelet-certificates-test.sh; do
  check "$unit" bash "$ROOT/apps/web/tests/$unit"
done

# ---- the cases that need a cluster of their own ----------------------------------
own_cluster() { # name script [kind config]
  local name="$1" script="$2" config="${3:-}"
  if ! kind create cluster --name "$name" --wait 120s ${config:+--config "$config"}; then
    bad "$script: the cluster could not be created"
    return
  fi
  KIND_CONTEXT="kind-$name" LOG_DIR="$LOGS/$name" \
    bash "$ROOT/apps/web/tests/kind/$script" || bad "$script failed (see its cases above)"
  kind delete cluster --name "$name"
}
kind delete cluster --name "${CTX#kind-}"
own_cluster lifecycle lifecycle.sh
own_cluster certs certificates.sh "$ROOT/apps/web/tests/kind/tls-bootstrap.yaml"

echo "failures: $FAILS"
[ "$FAILS" -eq 0 ]
