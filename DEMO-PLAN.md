# Demo video — plan & script (for the parent to produce)

Target: 2–3 minutes, 1920×1080, English narration + subtitles.
Covers: what Payables is, the Gno port + deposit model, live testnet proof.

## Beats

### Beat 1 — Hook (0:00–0:20)
- Visual: gnoweb dashboard of the live realm (invoices table, totals).
- Narration: "Payables is a stablecoin invoice registry for humans and AI
  agents on Gno.land. A payer deposits GNOT, anyone creates an invoice,
  and the payer — or an agent they authorized — settles it."
- On screen: realm path `gno.land/r/g1qg09…/payables`, testnet Onyx.

### Beat 2 — The problem it solves (0:20–0:50)
- Visual: split screen — Solidity PayablesAgent (Aevum) vs Gno realm.
- Narration: "It ports the Aevum PayablesAgent to Gno. The Solidity
  version never holds funds — it pulls the stablecoin with ERC-20
  transferFrom. Gno has no transferFrom, so this realm uses deposits:
  the payer deposits first, then pays from their balance."
- On screen: deposit-model diagram (payer → realm escrow → payee).

### Beat 3 — Agent allowance, the core control (0:50–1:30)
- Visual: terminal — `AuthorizeAgent` with cap 1 GNOT + expiry, then
  `PayInvoiceAsAgent` succeeding; then a second invoice over the cap
  failing; then `RevokeAgent`.
- Narration: "The key control is the agent allowance. An agent gets a
  spend cap and an expiry — it can never spend more than the cap, never
  after the expiry, and the owner can revoke it at any time. The spent
  amount is recorded before the coins move, so a re-entrant call cannot
  spend the same cap twice."
- On screen: the three guard results (over-cap rejected, expired
  rejected, revoked rejected) as real testnet txs.

### Beat 4 — Proof (1:30–2:20)
- Visual: GnoScan — deploy tx, deposit tx, pay-direct tx, pay-as-agent
  tx; then `gno test` output (41 tests pass); then the GitHub repo.
- Narration: "Everything here is real testnet transactions on Onyx, not
  a mock. Forty-one unit tests pass locally, the realm is deployed live,
  and the code is public."
- On screen: tx hashes + links (from DEPLOYMENT.md), repo URL
  https://github.com/danisefa/tavern-payables.

### Beat 5 — Close (2:20–2:40)
- Visual: gnoweb dashboard + repo README.
- Narration: "Payables — invoices humans and agents can both settle,
  with a cap the agent can never exceed. Code and deployment links are
  in the description."
- On screen: repo URL, realm path, hackathon name.

## Assets needed (parent to capture)

1. gnoweb screenshot/recording of the live realm dashboard (after deploy).
2. Terminal recordings of the E2E testnet calls (use the E2E script in
   `deploy/e2e-testnet.sh` once funded).
3. GnoScan pages for the deploy + E2E tx hashes (from DEPLOYMENT.md).
4. `gno test -v` output (41 passing) — capture locally.
5. GitHub repo page (https://github.com/danisefa/tavern-payables).

## Honest limits to state on screen / in the description

- Testnet only (Onyx); no mainnet, no real funds.
- The realm custodies deposits (escrow model), unlike the Solidity
  version — say so plainly.
- The agent can only spend the owner's deposited funds, within cap/expiry.
