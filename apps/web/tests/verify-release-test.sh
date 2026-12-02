#!/usr/bin/env bash
# verify_release_file: missing cosign bundle, and optional catalog entries.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source "$ROOT/public/kwatch.sh"
set +e
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
printf 'hello\n' > "$D/f"
SUM=$(shasum -a 256 "$D/f" | awk '{print $1}')
MODE=ok
curl() { # emulate release downloads
  local out="" a
  while [ $# -gt 0 ]; do [ "$1" = -o ] && out="$2"; a="$1"; shift; done
  case "$a" in
    */SHA256SUMS) [ "$MODE" = nosums ] && { printf 404; return 0; }
      if [ "$MODE" = noentry ]; then echo "$SUM  deploy/other.yaml" > "$out"
      elif [ "$MODE" = bad ]; then echo "$(printf 0%.0s {1..64})  deploy/x.tsv" > "$out"
      else echo "$SUM  deploy/x.tsv" > "$out"; fi; printf 200 ;;
    */SHA256SUMS.sigstore.json) printf 404 ;;
  esac
}
ui_warn() { :; }; ui_detail() { :; }
have_command() { [ "$1" = cosign ] && [ "${COSIGN:-1}" = 1 ] || command -v "$1" >/dev/null; }
fail() { echo "FAIL: $*" >&2; exit 1; }
unset KWATCH_ALLOW_UNVERIFIED
COSIGN=1 MODE=ok; verify_release_file v1.0.0-rc.20 deploy/x.tsv "$D/f" && fail "rc.20 cosign no bundle should fail"
KWATCH_ALLOW_UNVERIFIED=1 verify_release_file v1.0.0-rc.20 deploy/x.tsv "$D/f" || fail "override"
verify_release_file v1.0.0-rc.19 deploy/x.tsv "$D/f" || fail "rc.19 no bundle ok"
COSIGN=0 verify_release_file v1.0.0 deploy/x.tsv "$D/f" || fail "no cosign ok"
MODE=noentry; COSIGN=0 verify_release_file v1.0.0 deploy/x.tsv "$D/f" optional || fail "optional noentry"
COSIGN=0 verify_release_file v1.0.0 deploy/x.tsv "$D/f" && fail "required noentry"
MODE=nosums; COSIGN=0 verify_release_file v1.0.0 deploy/x.tsv "$D/f" optional || fail "optional nosums"
MODE=bad; COSIGN=0 verify_release_file v1.0.0 deploy/x.tsv "$D/f" optional && fail "mismatch"
echo "verify-release-test: ok"
