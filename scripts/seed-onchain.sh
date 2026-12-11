#!/usr/bin/env bash
# usage: scripts/seed-onchain.sh <recipient-address>
#
# Seeds the live forge on Onyx: Gather twice, craft an ingot then a sword,
# transfer 1 wood to the recipient. Prompts for the KEY password on each call.
#
# Env overrides: KEY (default dev), COOLDOWN_WAIT (default 40s), FORGE_VER (default v1).
set -euo pipefail

KEY="${KEY:-dev}"
COOLDOWN_WAIT="${COOLDOWN_WAIT:-40}"
FORGE_VER="${FORGE_VER:-v1}"
F="gno.land/r/g1j9c3manpp89kdyhjjqqyugty70kjy5w4sw9y0m/forge/$FORGE_VER"
REMOTE="https://rpc.onyx.testnets.gno.land:443"
CHAIN_ID="onyx-1"
GNOWEB="https://latest.testnets.gno.land/r/g1j9c3manpp89kdyhjjqqyugty70kjy5w4sw9y0m/forge/$FORGE_VER"

die() { printf 'seed: error: %s\n' "$*" >&2; exit 1; }

[ $# -eq 1 ] || die "usage: $0 <recipient-address>  (e.g. the address of your guest key)"
TO="$1"
case "$TO" in
  g1*) ;;
  *) die "recipient does not look like a g1 address: $TO" ;;
esac
command -v gnokey >/dev/null || die "gnokey not found in PATH"

call() {
  local func="$1"; shift
  echo
  echo "==> $func $*"
  gnokey maketx call \
    -pkgpath "$F" \
    -func "$func" \
    "$@" \
    -gas-wanted 20000000 \
    -gas-fee 25000ugnot \
    -max-deposit 1000000ugnot \
    -chainid "$CHAIN_ID" \
    -remote "$REMOTE" \
    "$KEY"
}

echo "seeding forge as key '$KEY', recipient $TO"
call Gather
echo
echo "waiting ${COOLDOWN_WAIT}s for the 10-block cooldown..."
sleep "$COOLDOWN_WAIT"
call Gather
call Craft -args ingot
call Craft -args sword
call Transfer -args "$TO" -args wood -args 1

echo
echo "done. check:"
echo "  home       $GNOWEB"
echo "  inventory  $GNOWEB:inv/$(gnokey list 2>/dev/null | sed -n "s/.*${KEY} (local) - addr: \([^ ]*\).*/\1/p" | head -1)"
echo "  recipient  $GNOWEB:inv/$TO"
