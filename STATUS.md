# Status — Gnome Tavern Payables (2026-12-03 ~13:23 UTC / ~20:23 WIB)

## Done
- Realm `payables/payables.gno` written fresh from the Solidity spec + Gno docs.
- `gno fmt` + `gno lint` clean; **`gno test` 41/41 PASS** (invoice lifecycle,
  deposit/withdraw, direct + agent payments, cap/expiry/revoke, double-pay
  and cancel guards, zero-amount/zero-address guards, Render, GNOT format).
- GitHub repo live + verified: **https://github.com/danisefa/tavern-payables**
  (public, master, remote commit `df946137e2826b2bca6dc68a1835257690968045`,
  11 files). Local HEAD `9320296`.
- Demo plan: `DEMO-PLAN.md`. E2E script: `deploy/e2e-testnet.sh`.
- Deployer key `g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75` (mnemonic only in
  `deploy/deployer.txt`, 600). E2E key `g13q6knrxeyuaxuw8wue3vsg28g3cq5hm07mrcqs`
  (payee+agent; mnemonic only in `deploy/e2e-key.txt`, 600).
- Payment model: escrow/deposit (Gno has no ERC-20 transferFrom); documented
  in README + realm header.

## Blocked — needs the parent (browser task)
1. **Faucet (hCaptcha).** The deployer has 0 GNOT. Fund it at
   https://faucet.gno.land — paste address
   `g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75`, pick testnet **onyx-1**,
   solve the hCaptcha, submit. Tokens arrive in seconds. This needs a live
   browser; a subagent cannot do it (no browser + captcha).
2. **Patched gnokey build (in progress).** Stock `gnokey` cannot reach the
   testnet RPC from this VM: its Tendermint client does a raw TCP dial and
   ignores the egress proxy (direct egress is blocked). Fix: one-line patch
   in the v1.8.1 release source (`Proxy: http.ProxyFromEnvironment` in
   `tm2/pkg/bft/rpc/lib/client/http/client.go`), building
   `~/workspace/gno/bin/gnokey-patched`. Build started ~13:15 UTC, still
   running (Go module downloads through the shared proxy are slow; ~228M
   cached at 13:23 UTC). Session `proc_c73b5941d7a1`. Verify with
   `~/workspace/gno/bin/gnokey-patched query bank/balances/<addr> -remote
   https://rpc.latest.testnets.gno.land:443` once it lands.

## Not done (needs the two items above)
- `gnokey maketx addpkg` deploy to onyx-1; record deploy tx + GnoScan link
  in `DEPLOYMENT.md`.
- E2E on testnet via `deploy/e2e-testnet.sh` (uses `GNOKY=.../gnokey-patched`).
- gnodev install: GitHub API rate limit exhausted (shared IP), reset
  ~13:47 UTC; retry after. Nice-to-have only (`gno test` already covers
  testing; gnoweb preview comes from the live deployment).
- Demo video + DoraHacks Build/submit: parent handles (see DEMO-PLAN.md).

## Toolchain notes (for the next run)
- `GNOROOT=$HOME/workspace/gno-1.8.1` (v1.8.1 release source) is required
  for `gno fmt/lint/test` — the prebuilt `gno` looks for stdlibs there.
- `gno`/`gnokey` v1.8.1 in `~/workspace/gno/bin/`. Go 1.25.9 in `~/workspace/go/bin/`.
- Test runtime facts: fixed block time 1234567890; `SetOriginCaller` /
  `SetOriginSend` and exported crossing calls must be made directly from
  the test function (not via helpers); a panic in a crossing function is
  an abort, caught by `revive()` (not `recover()`); tests in one file
  share realm state (assert relative deltas).
