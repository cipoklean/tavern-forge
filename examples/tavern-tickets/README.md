# Tavern Tickets — Minimal `grc1155/v0` Starter Realm

A ~120-line copy-paste template for any Gno realm that needs multi-token passes, badges, tickets, or rewards on top of the already-live `grc1155/v0` library on Onyx.

## Use it in your own namespace (5 minutes)

1. Copy `examples/tavern-tickets/` into your repo.
2. In `gnomod.toml`, change `module` to your own path:
   ```toml
   module = "gno.land/r/<your-g1-address>/tickets/v0"
   gno = "0.9"
   ```
3. In `tickets.gno`, update `realmPath` to match (`"/r/<your-g1-address>/tickets/v0"`).
4. Test locally:
   ```sh
   gno lint .
   gno test -v .
   ```
5. Deploy to Onyx (`grc1155/v0` is already `live`, so there is no extra parent-package approval wait):
   ```sh
   gnokey maketx addpkg \
     -pkgpath gno.land/r/<your-g1-address>/tickets/v0 \
     -pkgdir . \
     -gas-fee 250000ugnot -gas-wanted 200000000 -max-deposit 30000000ugnot \
     -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 \
     <your-key>
   ```

## What this template shows

- Keeping `*grc1155.PrivateLedger` private while exporting `Token() *grc1155.Token` for reads and cross-realm `RealmTeller` composability.
- Issuer-gated `Issue` (`ledger.Mint`) and holder-initiated `Redeem` (`ledger.Burn`).
- Self transfers (`Transfer`) and operator-delegated transfers (`SetApprovalForAll` + `TransferFrom`) via `ledger.CallerTeller()`.
- `O(log n + page)` holder enumeration in `Render` using `token.HoldingsAfter(...)`.
