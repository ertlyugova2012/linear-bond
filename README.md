# linear-bond

A fixed-maturity bond contract. Each bond is bought at a fixed price
and redeemed for a fixed value after maturity. The contract tracks
outstanding bonds, reserve liability, and per-user positions.

Compile with solc:

solc --bin --abi LinearBond.sol
