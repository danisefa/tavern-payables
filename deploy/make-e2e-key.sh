#!/bin/bash
# Creates a fresh testnet-only E2E key (payee + agent for the testnet E2E).
# Stores the mnemonic + password ONLY in e2e-key.txt (mode 600).
# NEVER print the mnemonic. The key is testnet-only; it holds no real funds.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
KEYBASE="$DIR/e2e-keybase"
OUT="$DIR/e2e-key.txt"
GNOKY="${GNOKY:-$HOME/workspace/gno/bin/gnokey}"
mkdir -p "$KEYBASE"; chmod 700 "$KEYBASE"
# Random password (not the deployer password).
PASS="$(head -c 24 /dev/urandom | base64 | tr -d '/+=' | head -c 24)"
TMP="$(mktemp)"
printf '%s\n%s\n' "$PASS" "$PASS" | "$GNOKY" add e2e -home "$KEYBASE" -insecure-password-stdin > "$TMP" 2>&1 || { cat "$TMP"; rm -f "$TMP"; exit 1; }
ADDR="$(grep -o 'addr: g1[a-z0-9]*' "$TMP" | head -1 | cut -d' ' -f2)"
MNEMONIC="$(grep -A1 -i 'mnemonic' "$TMP" | tail -1)"
{
  echo "$MNEMONIC"
  echo "$PASS"
} > "$OUT"
chmod 600 "$OUT"
rm -f "$TMP"
echo "E2E key address: $ADDR"
echo "Mnemonic + password stored ONLY in $OUT (600). Do not print or share it."
