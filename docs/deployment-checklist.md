# Deployment checklist

1. Choose an administrator address that can fund the reserve and pause sales.
2. Pick a maturity timestamp in the future. The constructor rejects past timestamps.
3. Set `pricePerBond` in wei. Set `redemptionPerBond` at or above the purchase price.
4. Deploy `LinearBond.sol` with solc 0.8.20 or newer.
5. Call `fund()` with enough reserve to cover expected redemptions.
6. Verify `terms()` and `outstandingLiability()` after deployment.
7. Keep `setPaused(true)` ready if sales need to stop before maturity.
8. After maturity, holders call `redeem()` until their balances reach zero.
9. Use `withdrawSurplus()` only for reserve above the remaining liability.
10. Recheck `reserveSurplus()` before each withdrawal.

The contract has no owner-only redemption path. The administrator cannot block a matured redemption when the reserve is sufficient.
