#!/usr/bin/env bash
# Node certificates: which kubelets are self-signed, which requests are safe to
# approve, and what the operator is told. kubectl is a stub.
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

# ---- whose nodes -------------------------------------------------------------
kubectl() { printf '%b' "$IDS"; }
IDS='\n\n'; kubelet_nodes_editable; eq "kubeadm nodes" "$?" 0
IDS='kind://docker/kind/a\n'; kubelet_nodes_editable; eq "kind nodes" "$?" 0
IDS='\naws:///us-east-1a/i-1\n'; kubelet_nodes_editable; eq "cloud nodes are left alone" "$?" 1

# ---- what the operator is told -----------------------------------------------
for f in ui_info ui_warn ui_detail ui_success; do
  eval "$f() { printf '%s\n' \"\$*\" >>\"$T/out\"; }"
done
told() { : >"$T/out"; IDS="$1"; kubelet_show_steps "$(printf 'n1\nn2')"; cat "$T/out"; }
got=$(told '\n')
has "names the nodes" "$got" "2 node(s), so disk and volume use will be missing: n1, n2"
has "gives the setting" "$got" "serverTLSBootstrap: true"
has "gives the restart" "$got" "systemctl restart kubelet"
has "cloud nodes: the node pool" "$(told 'aws:///us-east-1a/i-1\n')" "node pool"

# ---- approval ----------------------------------------------------------------
kubelet_request_valid() { [ "$1" = c1 ] || { echo "it is in another name" >&2; return 1; }; }
confirm_action() { return "$ANSWER"; }
with_loading() { shift; "$@"; }
kubectl() { echo "$*" >>"$T/calls"; }
for ANSWER in 1 0; do
  : >"$T/calls"; : >"$T/out"
  kubelet_offer_approval "$(printf 'c1|n1\nc2|n2')"
  eq "answer $ANSWER: approved" "$(cat "$T/calls")" \
    "$([ "$ANSWER" = 1 ] || echo "certificate approve c1")"
  has "answer $ANSWER: the bad request is left alone" "$(cat "$T/out")" "n2 alone: it is in another name"
done

# ---- the manager never changes a node ----------------------------------------
if grep -Eq 'privileged: true|nsenter|hostPID' "$ROOT/public/kwatch.sh"; then
  fail "the installer runs a privileged Pod"
else
  ok "the installer runs no privileged Pod"
fi

# ---- the last words of an install ----------------------------------------------
summary() (
  READY="$1" NAMES="$2" SELF="$3" DASH="$4"
  UI_BOLD="" UI_RESET="" UI_GREEN="" UI_RED="" UI_YELLOW="" UI_BRAND=""
  deployment_name() { printf kwatch; }
  kubectl() { printf '%s' "$READY"; }
  configured_alert_providers() { [ -z "$NAMES" ] || printf '%s\n' $NAMES; }
  kubelet_check_is_off() { return 1; }
  kubelet_pending_requests() { :; }
  kubelet_self_signed_nodes() { printf '%s' "$SELF"; }
  dash_version_ok() { return 0; }
  dash_state() { DASH_STATE="$DASH"; }
  install_summary 2>&1
)
GOT=$(summary 1 "slack ntfy" "" local)
has "summary: running" "$GOT" "watching your cluster"
has "summary: both channels" "$GOT" "set up for slack, ntfy"
has "summary: node stats" "$GOT" "no certificate problem found"
has "summary: dashboard" "$GOT" "on, local only"
GOT=$(summary "" "" n1 off)
has "summary: not ready" "$GOT" "not ready yet"
has "summary: no channel" "$GOT" "no destination"
has "summary: node stats missing" "$GOT" "partly missing"
has "summary: dashboard off" "$GOT" "to turn it on"

[ "$FAILS" -eq 0 ] || { printf '%s failed\n' "$FAILS" >&2; exit 1; }
echo "PASS: kubelet certificates"
