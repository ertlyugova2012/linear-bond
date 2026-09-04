# Storage and accounting notes

`LinearBond.sol` keeps the bond series terms immutable and tracks sold and redeemed bonds in storage.

## Immutable terms

- `maturity` is the first timestamp when `redeem()` succeeds.
- `pricePerBond` is the exact `msg.value` required per bond in `buy()`.
- `redemptionPerBond` is the payout per bond in `redeem()`.
- The constructor rejects zero prices and redemption values below the purchase price.

## Mutable accounting

- `totalBonds` increases on every purchase.
- `totalRedeemed` increases on every redemption.
- `bondBalance` and `redeemedBonds` track each holder.
- `outstandingBonds()` is `totalBonds - totalRedeemed`.

## Reserve invariant

The contract should hold at least:

`outstandingBonds() * redemptionPerBond`

`reserveSurplus()` reports any balance above that liability. The admin can withdraw only the surplus, so outstanding bonds remain covered.

## View helpers

`terms()`, `positionOf()`, `quoteCost()`, and `quotePayout()` are read-only helpers for dashboards and scripts. `isMature()` and `timeToMaturity()` expose the redemption window without changing state.
