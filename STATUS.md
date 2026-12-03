# Status — Gnome Tavern Payables (updated 2026-12-03 ~21:00 WIB)

## Done
- Realm `payables/payables.gno` written fresh from the Solidity spec + Gno docs.
- `gno fmt` + `gno lint` clean; **`gno test` 41/41 PASS** (invoice lifecycle,
  deposit/withdraw, direct + agent payments, cap/expiry/revoke, double-pay
  and cancel guards, zero-amount/zero-address guards, Render, GNOT format).
- GitHub repo live + verified: **https://github.com/danisefa/tavern-payables**
  (public, master).
- Demo plan: `DEMO-PLAN.md`. E2E script: `deploy/e2e-testnet.sh`.
- Deployer key `g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75` (mnemonic only in
  `deploy/deployer.txt`, 600). E2E key `g13q6knrxeyuaxuw8wue3vsg28g3cq5hm07mrcqs`
  (payee+agent; password in `deploy/e2e-key.txt`, 600).
- Payment model: escrow/deposit (Gno has no ERC-20 transferFrom); documented
  in README + realm header.
- **Faucet FUNDED 2026-12-03 ~20:55 WIB:** browser task solved the hCaptcha
  and the Onyx faucet accepted 100 GNOT for the deployer. Balance verified
  via `gnokey-patched query bank/balances/...`: `100000000ugnot`.
- **Patched gnokey WORKS:** `~/workspace/gno/bin/gnokey-patched` (proxy +
  DialContext fix in the v1.8.1 source). The earlier 60s timeouts were
  transient — a later `query bank/balances` completed in <1s and an strace
  showed it dialing the egress proxy (198.19.0.1:3128) correctly. The RPC
  itself is healthy (curl answers in <1s). A minimal Go repro with the same
  Transport config also works (647ms).
- **DEPLOYED 2026-12-03 ~20:56 WIB:** realm live at
  `gno.land/r/g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75/payables`, height
  1597337, tx `3eeb1b400f976257f31076e2bd4d2111d5c00e7d7a2709c6675532ae6a20a5ad`
  (verified `success:true` via the node's RPC `/tx`). Gas used 57,261,576.
- **E2E PASSED 2026-12-03 ~20:56 WIB:** all 9 steps in
  `deploy/e2e-testnet.sh` succeeded on testnet (heights 1597349–1597358):
  fund e2e, deposit 1 GNOT, create + pay invoice #0 directly, create #1,
  authorize agent (cap 1 GNOT), pay #1 as agent (`paidByAgent: true`),
  revoke agent, create + cancel invoice #2. Tx hashes in `DEPLOYMENT.md`.

## Gas learnings (do not repeat the low values)
- `addpkg` deploy needs ~57.3M gas: use `-gas-wanted 65000000
  -gas-fee 1000000ugnot`. The first attempt with 5,000,000 failed
  out-of-gas in simulation (no gas spent).
- Realm calls need ~2.6–4.2M gas each: E2E script now uses
  `-gas-wanted 10000000 -gas-fee 50000ugnot` (was 2,000,000 / 2,000ugnot).
- `e2e-testnet.sh` had a bug: `DEPLOYER_PASS` read line 2 of
  `deployer.txt` (the mnemonic) instead of line 3 (`keybase_password`).
  Fixed to grep `^keybase_password: `. The `e2e-key.txt` password (line 2)
  was already correct.

## Caveats
- `e2e-key.txt` line 1 is a gnokey warning sentence, not the real 24-word
  mnemonic (`make-e2e-key.sh` captured the wrong line). The e2e key is safe
  in `deploy/e2e-keybase` and its password (line 2) works; only
  mnemonic-based recovery of the e2e key is unavailable. The deployer
  mnemonic in `deploy/deployer.txt` is correct.
- GnoScan returned 404 for the deploy tx from this VM and gnoweb does not
  connect from here, so `DEPLOYMENT.md` verifies via the node's RPC `/tx`
  endpoint instead. The GnoScan/gnoweb links there are the standard formats.
- `gno test` already covers testing; gnodev is nice-to-have only.

## Not done
- Demo video + DoraHacks Build/submit: parent handles (see DEMO-PLAN.md).
  Deadline 18 Dec 08:00 WIB.

## Toolchain notes (for the next run)
- `GNOROOT=$HOME/workspace/gno-1.8.1` (v1.8.1 release source) is required
  for `gno fmt/lint/test` — the prebuilt `gno` looks for stdlibs there.
- `gno`/`gnokey` v1.8.1 in `~/workspace/gno/bin/`. Go 1.25.9 in `~/workspace/go/bin/`.
- Two Gno source trees exist: `~/workspace/gno-1.8.1/` (v1.8.1 release,
  patched) and `~/workspace/gno-src/` (older, unpatched — its
  `defaultHTTPClient` dials the RPC directly). Build the patched binary
  from `gno-1.8.1` only.
- Test runtime facts: fixed block time 1234567890; `SetOriginCaller` /
  `SetOriginSend` and exported crossing calls must be made directly from
  the test function (not via helpers); a panic in a crossing function is
  an abort, caught by `revive()` (not `recover()`); tests in one file
  share realm state (assert relative deltas).
