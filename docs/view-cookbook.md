# View helper cookbook

These examples use `cast call` as a generic JSON-RPC client. The contract itself has no external imports.

## Read terms

cast call $BOND 'terms()(uint256,uint256,uint256,uint256,uint256)'

## Quote a purchase

cast call $BOND 'quoteCost(uint256)(uint256)' 10

## Read a position

cast call $BOND 'positionOf(address)(uint256,uint256,uint256)' $HOLDER

## Check reserve coverage

cast call $BOND 'outstandingLiability()(uint256)'
cast call $BOND 'reserveSurplus()(uint256)'

If `reserveSurplus()` is zero, the reserve exactly covers outstanding redemptions. If it is lower than expected, fund the contract before maturity.
