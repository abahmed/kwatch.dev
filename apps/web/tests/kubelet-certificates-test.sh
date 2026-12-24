#!/usr/bin/env bash
# Node certificates: which kubelets are self-signed, which requests are safe to
# approve, and a node that cannot be finished is put back. kubectl is a stub.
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

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
sleep() { :; }
KUBELET_WAIT_STEPS=3

# ---- certificate state -------------------------------------------------------
kubectl() { printf '%s' "$CONFIGZ"; }
state() { CONFIGZ="$1"; kubelet_cert_state n1; }
eq "bootstrap on" "$(state '{"kubeletconfig":{"serverTLSBootstrap": true}}')" ok
eq "no setting" "$(state '{"kubeletconfig":{"rotateCertificates":true}}')" self
eq "own self-signed file" "$(state '{"kubeletconfig":{"tlsCertFile":"/var/lib/kubelet/pki/kubelet.crt"}}')" self
eq "operator's certificate" "$(state '{"kubeletconfig":{"tlsCertFile":"/etc/pki/node.crt"}}')" ok
eq "not readable" "$(state '')" unknown

# ---- certificate requests ----------------------------------------------------
request() { # subject, alternative names
  openssl req -new -newkey rsa:2048 -nodes -keyout /dev/null -subj "$1" \
    -addext "subjectAltName=$2" 2>/dev/null | openssl base64 -A
}
GOOD=$(request "/O=system:nodes/CN=system:node:n1" "DNS:n1,IP:10.0.0.1,IP:fd00::1")
OTHER_IP=$(request "/O=system:nodes/CN=system:node:n1" "DNS:n1,IP:10.0.0.10")
OTHER_DNS=$(request "/O=system:nodes/CN=system:node:n1" "DNS:kubernetes.default,IP:10.0.0.1")
OTHER_CN=$(request "/O=system:nodes/CN=system:node:n2" "DNS:n1,IP:10.0.0.1")
EMAIL=$(request "/O=system:nodes/CN=system:node:n1" "DNS:n1,email:a@example.test")
kubectl() {
  case "$*" in
    "get csr c1 "*) printf '%s|%s|%s|%s' "$USER_" "$GROUPS_" "$USAGES" "$REQ" ;;
    "get node n1 "*) printf '10.0.0.1\nfd00::1\nn1\n' ;;
  esac
}
check() { # label, wanted text ("" = valid), user, groups, usages, request
  local got
  USER_="$3" GROUPS_="$4" USAGES="$5" REQ="$6"
  if got=$(kubelet_request_valid c1 n1 2>&1); then got=valid; fi
  has "$1" "$got" "${2:-valid}"
}
U=system:node:n1 G="system:nodes system:authenticated" S="digital signature server auth"
check "valid request" "" "$U" "$G" "$S" "$GOOD"
check "valid with key encipherment" "" "$U" "$G" "key encipherment $S" "$GOOD"
check "another node asked" "not sent by n1" system:node:n2 "$G" "$S" "$GOOD"
check "not in the nodes group" "not sent by a node" "$U" system:authenticated "$S" "$GOOD"
check "client certificate" "more than a server" "$U" "$G" "$S client auth" "$GOOD"
check "no server usage" "not for a server" "$U" "$G" "client auth" "$GOOD"
check "an address that only starts the same" "asks for 10.0.0.10" "$U" "$G" "$S" "$OTHER_IP"
check "another name" "kubernetes.default" "$U" "$G" "$S" "$OTHER_DNS"
check "another subject" "another name" "$U" "$G" "$S" "$OTHER_CN"
check "an e-mail name" "unexpected name" "$U" "$G" "$S" "$EMAIL"
check "not a request" "cannot be decoded" "$U" "$G" "$S" "bm90IGE="

# ---- one node ----------------------------------------------------------------
LOG="$T/log"
kubelet_run_fix_pod() { echo "pod $2" >>"$LOG"; [ "$2" != "${POD_FAILS:-}" ]; }
kubelet_pending_requests() { [ -e "$T/approved" ] || printf 'c1|n1\nc9|n9\n'; }
kubelet_approve() { echo "approve $1" >>"$LOG"; [ "${REFUSE:-}" != 1 ] || { echo "it asks for x" >&2; return 1; }; : >"$T/approved"; }
kubelet_cert_state() { if [ -e "$T/approved" ]; then printf ok; else printf unknown; fi; }
fix() { : >"$LOG"; rm -f "$T/approved"; ERR=$(kubelet_fix_node n1 2>&1); RC=$?; }
fix
eq "node fixed" "$RC" 0
eq "only its own request is approved" "$(paste -sd, "$LOG")" "pod on,approve c1"
REFUSE=1; fix; REFUSE=""
eq "refused request fails" "$RC" 1
eq "refused request puts the node back" "$(paste -sd, "$LOG")" "pod on,approve c1,pod undo"
has "refused request says why" "$ERR" "it asks for x. Its settings were put back"
POD_FAILS=on; fix; POD_FAILS=""
eq "a change that did not happen is not undone" "$RC $(paste -sd, "$LOG")" "1 pod on"

# ---- whose nodes -------------------------------------------------------------
kubectl() { printf '%b' "$IDS"; }
IDS='\n\n'; kubelet_nodes_editable; eq "kubeadm nodes" "$?" 0
IDS='kind://docker/kind/a\n'; kubelet_nodes_editable; eq "kind nodes" "$?" 0
IDS='\naws:///us-east-1a/i-1\n'; kubelet_nodes_editable; eq "cloud nodes are left alone" "$?" 1

# ---- the setting for new nodes -----------------------------------------------
kubectl() {
  case "$*" in
    *"get configmap"*) printf 'kind: KubeletConfiguration\nserverTLSBootstrap: false\nstaticPodPath: /x' ;;
    *patch*) while [ "$1" != --patch-file ]; do shift; done; cat "$2" >"$T/patch" ;;
  esac
}
kubelet_fix_new_nodes
eq "setting saved once" "$(cat "$T/patch")" "data:
  kubelet: |
    kind: KubeletConfiguration
    staticPodPath: /x
    serverTLSBootstrap: true"

# ---- the script for the node -------------------------------------------------
for mode in on undo; do
  if kubelet_fix_script "$mode" | sh -n; then ok "$mode script parses"; else fail "$mode script parses"; fi
done

[ "$FAILS" -eq 0 ] || { printf '%s failed\n' "$FAILS" >&2; exit 1; }
echo "PASS: kubelet certificates"
