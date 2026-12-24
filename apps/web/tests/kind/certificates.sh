#!/usr/bin/env bash
# On a cluster with serverTLSBootstrap: true, run by installer-kind.yml. The
# installer approves genuine kubelet-serving requests after a yes, none after a
# no, and leaves every other request alone.
set -uo pipefail
# shellcheck source=lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

NS=kwatch REL=kwatch
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

nodes() { k get nodes -o 'jsonpath={range .items[*]}{.metadata.name}{"\n"}{end}'; }
node_ip() { k get node "$1" -o 'jsonpath={.status.addresses[?(@.type=="InternalIP")].address}'; }
# name and condition types of every request
requests() {
  k get csr -o 'jsonpath={range .items[*]}{.metadata.name} {.spec.signerName} {.status.conditions[*].type}{"\n"}{end}' | sort
}
pending_genuine() {
  requests | grep ' kubernetes.io/kubelet-serving $' | grep -v '^bogus-' || true
}
verifies() { # node
  local ip
  ip=$(node_ip "$1")
  timeout 20 openssl s_client -connect "$ip:10250" -CAfile "$T/ca.crt" \
    -verify_ip "$ip" -verify_return_error </dev/null
}

echo "## serverTLSBootstrap: true" >>"$SUMMARY"
k config view --raw --minify --flatten -o 'jsonpath={.clusters[0].cluster.certificate-authority-data}' |
  base64 -d >"$T/ca.crt"
for i in $(seq 1 30); do
  [ "$(pending_genuine | wc -l)" -ge "$(nodes | wc -l)" ] && break
  sleep 5
done
check "every node has a waiting request" test "$(pending_genuine | wc -l)" -ge 2
while IFS= read -r node; do
  check "$node does not verify before approval" bash -c "! timeout 20 openssl s_client -connect $(node_ip "$node"):10250 -CAfile '$T/ca.crt' -verify_return_error </dev/null"
done < <(nodes)

# ---- requests that must be left alone --------------------------------------------
NODE=$(nodes | grep -v control-plane | head -1)
OTHER=$(nodes | grep control-plane | head -1)
IP=$(node_ip "$NODE")
bogus() { # name signer subject-node alternative-names user group
  openssl req -new -newkey rsa:2048 -nodes -keyout /dev/null \
    -subj "/O=system:nodes/CN=system:node:$3" -addext "subjectAltName=$4" \
    -out "$T/$1.csr" 2>/dev/null
  k --as="$5" --as-group="$6" --as-group=system:authenticated create -f - >/dev/null <<YAML
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata: { name: bogus-$1 }
spec:
  signerName: $2
  request: $(base64 -w0 <"$T/$1.csr")
  usages: ["digital signature", "server auth"]
YAML
}
# Impersonating a node needs to be allowed to create the request as it.
k create clusterrole bogus-csr --verb=create --resource=certificatesigningrequests >/dev/null
k create clusterrolebinding bogus-csr --clusterrole=bogus-csr --group=system:nodes --group=system:authenticated >/dev/null
S=kubernetes.io/kubelet-serving
U="system:node:$NODE"
check "made: wrong signer" bogus signer example.test/serving "$NODE" "DNS:$NODE,IP:$IP" "$U" system:nodes
check "made: foreign address" bogus address "$S" "$NODE" "DNS:$NODE,IP:10.99.99.99" "$U" system:nodes
check "made: foreign name" bogus name "$S" "$NODE" "DNS:kubernetes.default.svc,IP:$IP" "$U" system:nodes
# A node cannot even ask in another node's name: the API server refuses it. The
# installer's own check of the name is covered by kubelet-certificates-test.sh.
REFUSED=$(bogus subject "$S" "$OTHER" "DNS:$NODE,IP:$IP" "$U" system:nodes 2>&1)
printf '%s\n' "$REFUSED"
check "the API server refuses another node's name" grep -qiE 'forbidden|invalid|denied' <<<"$REFUSED"
check "made: not sent by the node" bogus sender "$S" "$NODE" "DNS:$NODE,IP:$IP" someone system:nodes
k delete clusterrolebinding bogus-csr >/dev/null
k delete clusterrole bogus-csr >/dev/null

untouched_bogus() { # label
  eqv "$1: the four other requests are untouched" \
    "$(requests | grep '^bogus-' | awk 'NF==2' | wc -l | tr -d ' ')" 4
}

# ---- answer no -------------------------------------------------------------------
BEFORE=$(requests | awk 'NF>2')
APPROVE=n drive "$NS" "$REL" "$NEW" install install; rc=$?
eqv "no: installer exit code" "$rc" 0
check "no: kwatch is Ready" ready "$NS" "$REL"
check "no: it asked" grep -q 'Approve \[' "$LOGS/install.log"
eqv "no: nothing approved or denied" "$(requests | awk 'NF>2')" "$BEFORE"
untouched_bogus "no"

APPROVE=n drive "$NS" "$REL" "$NEW" nodestats nodestats-no; rc=$?
check "no (menu): it asked" grep -q 'Approve \[' "$LOGS/nodestats-no.log"
eqv "no (menu): nothing approved or denied" "$(requests | awk 'NF>2')" "$BEFORE"

# ---- answer yes ------------------------------------------------------------------
APPROVE=y drive "$NS" "$REL" "$NEW" nodestats nodestats-yes; rc=$?
eqv "yes: installer exit code" "$rc" 0
eqv "yes: no genuine request is left waiting" "$(pending_genuine)" ""
untouched_bogus "yes"
for reason in 'asks for 10.99.99.99' 'asks for kubernetes.default.svc'; do
  check "yes: says why ($reason)" grep -q "$reason" "$LOGS/nodestats-yes.log"
done
while IFS= read -r node; do
  ok=false
  for i in $(seq 1 24); do
    verifies "$node" >/dev/null 2>&1 && { ok=true; break; }
    sleep 5
  done
  eqv "yes: the certificate of $node verifies" "$ok" true
done < <(nodes)
check "yes: kubectl logs works" k -n "$NS" logs "deployment/$REL" --tail=1

echo "failures: $FAILS"
[ "$FAILS" -eq 0 ]
