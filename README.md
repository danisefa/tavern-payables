# Payables — stablecoin invoices for humans and AI agents on Gno.land

A Gno realm that lets anyone create an invoice asking a payer to pay a
payee in GNOT, and lets the payer authorize an AI agent to settle those
invoices within a strict spend cap and expiry. The agent can never spend
more than its cap, never after its expiry, and the owner can revoke it at
any time.

Built for the **Gnome Tavern Hackathon** (DoraHacks, Dec 2026). It is a
port of the [Aevum PayablesAgent](https://github.com/danisefa/aevum-payables-agent)
(Solidity, Aevum Builder Challenge #1) to a Gno realm on Gno.land testnet.

## Live deployment

- **Realm:** `gno.land/r/g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75/payables`
- **Network:** Gno.land testnet (Onyx, chain ID `onyx-1`)
- **Explorer (GnoScan):** https://gnoscan.io
- **gnoweb (realm dashboard):** https://gnoweb.io (rendered by `Render`)

> Deployment status, deploy tx hash and E2E testnet transaction hashes are
> recorded in [`DEPLOYMENT.md`](DEPLOYMENT.md) once the realm is live.

## What it does

| Function | Who | What |
|---|---|---|
| `Deposit` | anyone (payer) | Deposit GNOT into the realm; credited to the caller's tracked balance. |
| `Withdraw(amount)` | depositor | Return unspent deposit to the caller's wallet. |
| `CreateInvoice(payer, payee, amount, memo, dueDate)` | anyone | Ask `payer` to pay `payee` `amount` ugnot. Returns the invoice id. |
| `PayInvoice(id)` | the payer | Settle the invoice from the payer's deposit; the payee receives the GNOT. |
| `PayInvoiceAsAgent(id)` | an authorized agent | Settle the payer's invoice from the payer's deposit, within the agent's cap and expiry. |
| `CancelInvoice(id)` | the payee | Cancel an unpaid invoice. |
| `AuthorizeAgent(agent, cap, expiry)` | the payer (owner) | Authorize an agent with a spend cap and an expiry. Re-authorizing resets spent. |
| `RevokeAgent(agent)` | the payer (owner) | Revoke an agent immediately. |
| `GetInvoice(id)` / `InvoiceCount()` | anyone | Read invoices. |
| `GetAgentAllowance(owner, agent)` / `AgentRemaining(owner, agent)` | anyone | Read an agent's allowance and remaining spend. |
| `DepositBalance(addr)` / `RealmBalance()` | anyone | Read a tracked deposit and the realm's bank balance. |
| `Render(path)` | gnoweb | Markdown dashboard: totals, recent invoices, how-to. |

Invoice lifecycle: `Created` → `Paid` or `Cancelled`. A paid invoice can
never be paid again or cancelled; a cancelled invoice can never be paid.
Paying as an agent records the spent amount **before** the coins move, so
a re-entrant call cannot spend the same cap twice.

## How this Gno port differs from the Solidity original

The Solidity contract **never custodies funds**: paying pulls the
stablecoin straight from the payer to the payee with ERC-20
`transferFrom`, so the payer must approve the contract first.

Gno has no ERC-20 and no `transferFrom`: a realm cannot pull coins out
of a user's wallet. So this realm uses an **escrow / deposit model**:

1. A payer first deposits GNOT into the realm with `Deposit` (the coins
   arrive with the transaction's send envelope and are credited to the
   payer's tracked balance).
2. `PayInvoice` and `PayInvoiceAsAgent` draw from the payer's deposited
   balance and forward the coins to the payee with the chain banker.
3. A payer may withdraw any unspent deposit at any time with `Withdraw`.
4. An agent spends only the owner's deposited funds, within its cap and
   expiry, and the owner can revoke the authorization at any time.

The realm therefore **custodies the deposited GNOT**, unlike the Solidity
version. The invoice lifecycle and the allowance semantics (cap, spent,
expiry, active, revoke, re-authorize resets spent) are **identical** to
the Solidity original. The 27 Solidity test scenarios are ported
conceptually into the Gno test suite (see `payables/payables_test.gno`).

Amounts are in **ugnot** (1 GNOT = 1,000,000 ugnot).

## Run the tests

Requires Go and the Gno toolchain (`gno` ≥ v1.8.1). The Gno tool needs
its standard library source; point `GNOROOT` at a Gno source tree of the
same version (e.g. the v1.8.1 release):

```bash
export PATH="$HOME/workspace/gno/bin:$PATH"
export GNOROOT="$HOME/workspace/gno-1.8.1"
cd payables
gno fmt ./...
gno lint ./...
gno test -v ./...
```

41 tests, all passing: invoice lifecycle, deposit/withdraw, direct and
agent payments, cap/expiry/revoke, double-pay and cancel guards,
zero-amount / zero-address guards, the `Render` dashboard, and GNOT
formatting.

## Deploy (testnet, Onyx)

```bash
# 1. Get test GNOT from the faucet (faucet.gno.land) for your deployer key.
# 2. Deploy the realm:
gnokey maketx addpkg \
  -pkgpath "gno.land/r/<your-g1-address>/payables" \
  -pkgdir ./payables \
  -gas-fee 5000ugnot -gas-wanted 5000000 \
  -chainid onyx-1 -remote https://rpc.latest.testnets.gno.land:443 \
  <your-key-name>
# 3. Verify on GnoScan and exercise it (see DEPLOYMENT.md for the E2E script).
```

Deploy notes:

- The realm path embeds the deployer's address:
  `gno.land/r/<deployer-g1>/payables`. The `pkgPath` constant in
  `payables.gno` and the module path in `payables/gnomod.toml` must match
  the address you deploy from. Change both if you deploy from a different
  key.
- `Deposit` requires a direct user call (`cur.Previous().IsUserCall()`):
  the send envelope belongs to the whole transaction, so only a direct
  wallet call may claim its coins as a deposit. This also rejects
  `maketx run` ephemeral realms, which could otherwise consume the send
  envelope before calling the function.
- `Render` sanitizes the invoice memo before printing it into the
  markdown table (a memo can contain `|` or newlines).
- `settle` checks the realm bank balance explicitly before sending, so a
  shortfall fails with a clear message instead of inside the native banker.

## Use it (testnet, Onyx)

```bash
RPC=https://rpc.latest.testnets.gno.land:443
REALM="gno.land/r/g1qg09d222yep2gfh3qnrwueh2x5jyl6qzxfvt75/payables"

# 1. Deposit 1 GNOT into the realm
gnokey maketx call -pkgpath "$REALM" -func Deposit \
  -send 1000000ugnot -gas-fee 2000ugnot -gas-wanted 2000000 \
  -chainid onyx-1 -remote $RPC <your-key>

# 2. Create an invoice (payee asks payer for 0.5 GNOT, due in 7 days)
DUE=$(( $(date +%s) + 604800 ))
gnokey maketx call -pkgpath "$REALM" -func CreateInvoice \
  -args <payer-g1> -args <payee-g1> -args 500000 -args "API credits" -args $DUE \
  -gas-fee 2000ugnot -gas-wanted 2000000 \
  -chainid onyx-1 -remote $RPC <your-key>

# 3a. Pay it directly (as the payer)
gnokey maketx call -pkgpath "$REALM" -func PayInvoice -args 0 \
  -gas-fee 2000ugnot -gas-wanted 2000000 \
  -chainid onyx-1 -remote $RPC <your-key>

# 3b. Or authorize an agent (cap 1 GNOT, expiry in 30 days), then let the agent pay
EXP=$(( $(date +%s) + 2592000 ))
gnokey maketx call -pkgpath "$REALM" -func AuthorizeAgent \
  -args <agent-g1> -args 1000000 -args $EXP \
  -gas-fee 2000ugnot -gas-wanted 2000000 \
  -chainid onyx-1 -remote $RPC <your-key>
gnokey maketx call -pkgpath "$REALM" -func PayInvoiceAsAgent -args 0 \
  -gas-fee 2000ugnot -gas-wanted 2000000 \
  -chainid onyx-1 -remote $RPC <agent-key>
```

## Project layout

```
payables/
  payables.gno       the realm (invoices, deposits, agent allowances, Render)
  payables_test.gno  41 tests porting the 27 Solidity scenarios + Gno-specific cases
  gnomod.toml        module gno.land/r/<deployer>/payables (gno = "0.9")
deploy/
  make-key.sh        creates the fresh testnet-only deployer key (mnemonic to a 600 file)
  deployer.txt       deployer mnemonic + keybase password (600, never committed)
  keybase/           gnokey keybase (700, never committed)
```

## Security notes

- Testnet only. Never mainnet, never real funds. The deployer key is a
  fresh testnet-only key; its mnemonic lives only in `deploy/deployer.txt`
  (mode 600) and is never printed or committed.
- The realm custodies deposits (see the payment-model note above). Only
  deposit what you intend to pay; withdraw the rest.
- No code was copied from any existing Gno payment contract. The realm
  was written fresh from the Solidity spec and the Gno docs.

## License

MIT. See [LICENSE](LICENSE).
