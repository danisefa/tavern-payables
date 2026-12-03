# Deployment (testnet, Onyx)

> Status: **LIVE — deployed and E2E-verified on 2026-12-03 ~20:56 WIB.**

- **Realm:** `gno.land/r/g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75/payables`
- **Network:** Gno.land testnet (Onyx, chain ID `onyx-1`)
- **Deployer:** `g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75` (fresh testnet-only key; funded 100 GNOT from faucet.gno.land on 2026-12-03)
- **Deploy tx:** `3eeb1b400f976257f31076e2bd4d2111d5c00e7d7a2709c6675532ae6a20a5ad` (height 1597337; gas used 57,261,576 of 65,000,000 wanted; fee 1,000,000ugnot) — **verified on-chain via the node's own RPC `/tx` endpoint** (`success:true`, `Error: null`). GnoScan's main page returned 404 for this testnet hash from this VM (it may need the testnet network selected, or the tx not yet indexed); the standard link format is https://gnoscan.io/tx/3eeb1b400f976257f31076e2bd4d2111d5c00e7d7a2709c6675532ae6a20a5ad.
- **gnoweb link (expected, not verifiable from this VM — gnoweb does not connect from here):** https://testnet.gnoweb.io/r/gno.land/r/g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75/payables

## E2E on testnet (2026-12-03 ~20:56 WIB — all 9 steps passed)

Run via `GNOKY=~/workspace/gno/bin/gnokey-patched ./deploy/e2e-testnet.sh`.
Gas for realm calls: `-gas-wanted 10000000 -gas-fee 50000ugnot` (calls use
~2.6–4.2M gas each; the script's original 2,000,000 was too low and the
deploy itself needed 57.3M gas, so `addpkg` used `-gas-wanted 65000000
-gas-fee 1000000ugnot`).

| Step | Height | Tx hash (hex) |
|---|---|---|
| Deploy realm (`addpkg`) | 1597337 | `3eeb1b400f976257f31076e2bd4d2111d5c00e7d7a2709c6675532ae6a20a5ad` |
| Fund e2e key 0.5 GNOT (first attempt, before the gas fix) | 1597344 | `601787652be731e99a57d4083f8a266d08c2323e7f0fba081d8f356971376dae` |
| Fund e2e key 0.5 GNOT (re-run) | 1597349 | `2c1e833cfcb299b6325f56ce4e596401fbee8dfbf1fcfe6b082c21ef916afbb9` |
| Deposit 1 GNOT (payer) | 1597350 | `7e58b210bfcae266d035972107ac5aa6b765f5958fcf844c2f0e1599802b3722` |
| Create invoice #0 (0.5 GNOT) | 1597351 | `abb3a40c10f7db51c207468a6d7ce31d1ef8ea694053b5c7bc93a0ba0a3a0ba1` |
| Pay invoice #0 directly | 1597352 | `fd361f21916594202a43416041e29a8b30f1972fb206d98972ec711126eb8ef0` |
| Create invoice #1 (0.25 GNOT) | 1597353 | `e098a8d82f597e6f781f532d02a0739970bc5838c98ba377f1f18cda646bce33` |
| Authorize agent (cap 1 GNOT, 30d) | 1597354 | `a857a3f5fd7478226836fed807b7ee558373357e13db1709d1652bce899d3716` |
| Pay invoice #1 as agent | 1597355 | `f1abb6dd598c83a5b672b3684167ccea9986b2cefbafc6753c0da570b0fda648` |
| Revoke agent | 1597356 | `e2acfac933cf7e148a2470da90c6a47df69405ce3d784217b65426caddc94c5a` |
| Create invoice #2, then cancel it (payee) | 1597357–1597358 | `df8ab084a8ad4df2368e5a178c514538fe91f07a7a7ef95d23a75012828eaf9e` / `2d635ab5a0c16ad2c878dfa6d4f7e715a46c535b94d28ade7751450874a7ab32` |

What the E2E proved on-chain: deposit tracked per payer, direct payment
forwarded from the realm to the payee, agent payment honoured the cap and
recorded `paidByAgent: true`, revoke emitted `AgentRevoked`, and a
payee-cancelled invoice emitted `InvoiceCancelled`. Every tx above is
verifiable against the testnet node itself
(`https://rpc.latest.testnets.gno.land:443/tx?hash=0x<hash>`, `success:true`);

## Notes / caveats

- The deployer keybase password is the random value in
  `deploy/deployer.txt` (600, never printed); `maketx` needs it via
  `-insecure-password-stdin`.
- `e2e-key.txt` line 1 is a gnokey warning sentence, not the real
  24-word mnemonic (the capture in `make-e2e-key.sh` grabbed the wrong
  line). The e2e key itself is safe in `deploy/e2e-keybase` and its
  password (line 2 of that file) works for signing; only mnemonic-based
  recovery of the e2e key is unavailable. The deployer mnemonic in
  `deploy/deployer.txt` is correct.
- The stock `gnokey` cannot reach the testnet RPC from this VM (its
  Tendermint client dials directly, bypassing the egress proxy). Use the
  patched binary `~/workspace/gno/bin/gnokey-patched` (proxy + DialContext
  fix in the v1.8.1 source). The RPC itself is healthy (curl answers in
  <1s); the earlier 60s timeouts were transient.
