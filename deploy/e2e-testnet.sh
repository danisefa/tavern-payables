#!/bin/bash
# E2E exercise of the Payables realm on Gno.land testnet (Onyx).
# Run AFTER the deployer is funded from faucet.gno.land and the realm is
# deployed with `gnokey maketx addpkg`.
#
# Usage:
#   GNOKY=~/workspace/gno/bin/gnokey-patched ./deploy/e2e-testnet.sh
#   (defaults to gnokey on PATH; use the patched binary on this VM because
#   the stock gnokey RPC client cannot reach the network through the
#   egress proxy.)
#
# Roles:
#   deployer (payer)  g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75 — key "deployer"
#   e2e (payee+agent) g13q6knrxeyuaxuw8wue3vsg28g3cq5hm07mrcqs — key "e2e"
# The deployer funds the e2e key with a little GNOT for gas first.
#
# The script prints every tx hash. Record them in DEPLOYMENT.md.
# It stops on the first failure (set -e). Amounts are in ugnot.
set -euo pipefail

GNOKY="${GNOKY:-gnokey}"
PROJ="$HOME/workspace/gnome-tavern-payables"
KEYBASE="$PROJ/deploy/keybase"
E2E_KEYBASE="$PROJ/deploy/e2e-keybase"
REALM="gno.land/r/g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75/payables"
RPC="https://rpc.latest.testnets.gno.land:443"
CHAIN="onyx-1"
GAS_FEE="50000ugnot"
GAS_WANTED="10000000"

PAYER="g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75"
E2E="g13q6knrxeyuaxuw8wue3vsg28g3cq5hm07mrcqs"

DEPLOYER_PASS="$(grep '^keybase_password: ' "$PROJ/deploy/deployer.txt" | cut -d' ' -f2)"
E2E_PASS="$(sed -n '2p' "$PROJ/deploy/e2e-key.txt")"

# sign <keybase> <pass> <key> <maketx args...>
# Runs a maketx call with the password fed on stdin (never printed).
sign() {
  local keybase="$1"; local pass="$2"; local key="$3"; shift 3
  printf '%s\n' "$pass" | "$GNOKY" maketx "$@" \
    -gas-fee "$GAS_FEE" -gas-wanted "$GAS_WANTED" \
    -chainid "$CHAIN" -remote "$RPC" -home "$keybase" \
    -insecure-password-stdin "$key"
}

DUE=$(( $(date +%s) + 604800 ))   # 7 days
EXP=$(( $(date +%s) + 2592000 ))  # 30 days

echo "== 0. Fund the e2e key (0.5 GNOT for gas) from the deployer =="
sign "$KEYBASE" "$DEPLOYER_PASS" deployer send \
  -to "$E2E" -send 500000ugnot

echo "== 1. Deposit 1 GNOT (payer) =="
sign "$KEYBASE" "$DEPLOYER_PASS" deployer call -pkgpath "$REALM" -func Deposit \
  -send 1000000ugnot

echo "== 2. Create invoice #0: payer owes e2e 0.5 GNOT =="
sign "$KEYBASE" "$DEPLOYER_PASS" deployer call -pkgpath "$REALM" -func CreateInvoice \
  -args "$PAYER" -args "$E2E" -args 500000 -args "API credits" -args "$DUE"

echo "== 3. Pay invoice #0 directly (as payer) =="
sign "$KEYBASE" "$DEPLOYER_PASS" deployer call -pkgpath "$REALM" -func PayInvoice -args 0

echo "== 4. Create invoice #1: payer owes e2e 0.25 GNOT =="
sign "$KEYBASE" "$DEPLOYER_PASS" deployer call -pkgpath "$REALM" -func CreateInvoice \
  -args "$PAYER" -args "$E2E" -args 250000 -args "Agent task" -args "$DUE"

echo "== 5. Authorize e2e as agent (cap 1 GNOT, expiry 30d) =="
sign "$KEYBASE" "$DEPLOYER_PASS" deployer call -pkgpath "$REALM" -func AuthorizeAgent \
  -args "$E2E" -args 1000000 -args "$EXP"

echo "== 6. Pay invoice #1 as agent (signed by e2e key) =="
sign "$E2E_KEYBASE" "$E2E_PASS" e2e call -pkgpath "$REALM" -func PayInvoiceAsAgent -args 1

echo "== 7. Revoke agent =="
sign "$KEYBASE" "$DEPLOYER_PASS" deployer call -pkgpath "$REALM" -func RevokeAgent \
  -args "$E2E"

echo "== 8. Create invoice #2 then cancel it (signed by e2e as payee) =="
sign "$KEYBASE" "$DEPLOYER_PASS" deployer call -pkgpath "$REALM" -func CreateInvoice \
  -args "$PAYER" -args "$E2E" -args 100000 -args "Cancelled job" -args "$DUE"
sign "$E2E_KEYBASE" "$E2E_PASS" e2e call -pkgpath "$REALM" -func CancelInvoice -args 2

echo "== done. Record the tx hashes above in DEPLOYMENT.md =="
