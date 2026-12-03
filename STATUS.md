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
2. **Patched gnokey build (built, RPC query times out — needs a retry).**
   Stock `gnokey` cannot reach the testnet RPC from this VM: its Tendermint
   client does a raw TCP dial and ignores the egress proxy (direct egress
   is blocked). Fix: two-part patch in the v1.8.1 release source
   (`tm2/pkg/bft/rpc/lib/client/http/client.go`): (a) `Proxy:
   http.ProxyFromEnvironment` on the Transport, and (b) the DialContext
   must honor the address the Transport asks for (when a proxy is set,
   that is the proxy's address, so CONNECT reaches the proxy — the
   original ignored its arguments and always dialed the RPC directly).
   Binary: `~/workspace/gno/bin/gnokey-patched` (built 13:27 UTC, v2 with
   the DialContext fix). The query no longer fails with TLS/malformed
   errors (the proxy is now used), but `query bank/balances` times out
   with "context deadline exceeded" after ~60s — the request hangs
   somewhere (proxy CONNECT slow, or the Tendermint client timeout).
   **Needs a retry/investigation by the parent** (do not re-run blindly;
   the last attempt needed an approval that timed out). Verify with:
   `~/workspace/gno/bin/gnokey-patched query bank/balances/<addr> -remote
   https://rpc.latest.testnets.gno.land:443` (allow a long timeout).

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
