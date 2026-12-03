#!/bin/sh
# Create the fresh testnet-only Gno deployer keypair.
# The mnemonic + keybase password + address are written ONLY to
# deployer.txt (mode 600). The mnemonic never reaches stdout/stderr.
# The keybase itself lives under deploy/keybase (mode 700).
# Usage: sh make-key.sh   (prints only the public g1 address at the end)
set -eu

DIR="$(cd "$(dirname "$0")" && pwd)"
KEYBASE="$DIR/keybase"
OUT="$DIR/deployer.txt"
TMP="$DIR/.add-output.tmp"

export PATH="$HOME/workspace/gno/bin:$PATH"

mkdir -p "$KEYBASE"
chmod 700 "$KEYBASE"
rm -f "$TMP"

# Random keybase password (needed for every later signing operation).
if command -v openssl >/dev/null 2>&1; then
	PASS="$(openssl rand -hex 16)"
else
	PASS="$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')"
fi

# Create the key. All output (incl. the mnemonic) goes to $TMP, never to the terminal.
printf '%s\n%s\n' "$PASS" "$PASS" | gnokey add deployer -home "$KEYBASE" -insecure-password-stdin > "$TMP" 2>&1 || {
	echo "gnokey add failed; see $TMP (mnemonic may be inside — delete after reading)" >&2
	exit 1
}

# Extract the 24-word mnemonic line (exactly 24 lowercase words).
MNEMONIC="$(grep -E '^([a-z]+ ){23}[a-z]+$' "$TMP" | head -n 1)"
if [ -z "$MNEMONIC" ]; then
	echo "could not find mnemonic in gnokey output" >&2
	exit 1
fi

# Address (public) from the keybase listing.
ADDR="$(gnokey list -home "$KEYBASE" 2>/dev/null | grep -o 'g1[0-9a-z]*' | head -n 1)"
if [ -z "$ADDR" ]; then
	echo "could not find address in keybase" >&2
	exit 1
fi

# Write the single secret store, then destroy the intermediate output.
{
	echo "address: $ADDR"
	echo "mnemonic: $MNEMONIC"
	echo "keybase_password: $PASS"
	echo "keybase: $KEYBASE"
	echo "network: gno.land testnet (onyx-1) only — testnet funds, never mainnet"
} > "$OUT"
chmod 600 "$OUT"
rm -f "$TMP"

echo "$ADDR"
