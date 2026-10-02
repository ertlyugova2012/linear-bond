# linear-bond

A fixed-maturity bond contract. Each bond is bought at a fixed price
and redeemed for a fixed value after maturity. The contract tracks
outstanding bonds, reserve liability, and per-user positions.

Compile with solc:

solc --bin --abi LinearBond.sol

The public API includes `buy()`, `redeem()`, and view helpers for terms,
quotes, reserve surplus, and user positions. The contract has no imports
and compiles as a single file.
