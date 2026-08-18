// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LinearBond
/// @notice Fixed-maturity bond with a fixed purchase price and redemption value.
/// @dev Self-contained demo contract. All accounting is in wei.
contract LinearBond {
    /// @notice Bond terms returned by {terms}.
    struct Terms {
        uint256 maturity;
        uint256 pricePerBond;
        uint256 redemptionPerBond;
        uint256 totalBonds;
        uint256 totalRedeemed;
    }

    /// @notice User position returned by {positionOf}.
    struct Position {
        uint256 bonds;
        uint256 redeemed;
        uint256 claimable;
    }

    /// @notice Administrator allowed to fund, pause, and withdraw surplus.
    address public admin;

    /// @notice Timestamp when bonds become redeemable.
    uint256 public immutable maturity;

    /// @notice Wei required to buy one bond.
    uint256 public immutable pricePerBond;

    /// @notice Wei paid for one bond at redemption.
    uint256 public immutable redemptionPerBond;

    /// @notice Total bonds sold.
    uint256 public totalBonds;

    /// @notice Total bonds redeemed.
    uint256 public totalRedeemed;

    /// @notice Whether purchases are paused.
    bool public paused;

    /// @notice Reentrancy guard.
    uint256 private _locked = 1;

    /// @notice Bond balance for each holder.
    mapping(address => uint256) public bondBalance;

    /// @notice Redeemed bond count for each holder.
    mapping(address => uint256) public redeemedBonds;

    /// @notice Emitted when a holder buys bonds.
    event Bought(address indexed buyer, uint256 quantity, uint256 paid);

    /// @notice Emitted when a holder redeems bonds.
    event Redeemed(address indexed holder, uint256 quantity, uint256 payout);

    /// @notice Emitted when the administrator funds the reserve.
    event Funded(address indexed from, uint256 amount);

    /// @notice Emitted when surplus reserve is withdrawn.
    event SurplusWithdrawn(address indexed to, uint256 amount);

    /// @notice Emitted when purchases are paused or resumed.
    event PauseChanged(bool paused);

    /// @notice Emitted when admin changes.
    event AdminChanged(address indexed previousAdmin, address indexed newAdmin);

    error ZeroAddress();
    error InvalidMaturity();
    error InvalidTerms();
    error NotAdmin();
    error SalePaused();
    error SaleClosed();
    error ZeroQuantity();
    error IncorrectPayment();
    error InsufficientBonds();
    error NotMature();
    error InsufficientReserve();
    error TransferFailed();
    error SurplusExceeded();
    error ReentrantCall();

    modifier onlyAdmin() {
        if (msg.sender != admin) revert NotAdmin();
        _;
    }

    modifier nonReentrant() {
        if (_locked != 1) revert ReentrantCall();
        _locked = 2;
        _;
        _locked = 1;
    }

    /// @notice Deploys a bond series with fixed terms.
    /// @param admin_ Address allowed to manage the reserve.
    /// @param maturity_ Unix timestamp when redemption opens.
    /// @param pricePerBond_ Purchase price in wei for one bond.
    /// @param redemptionPerBond_ Redemption value in wei for one bond.
    constructor(
        address admin_,
        uint256 maturity_,
        uint256 pricePerBond_,
        uint256 redemptionPerBond_
    ) {
        if (admin_ == address(0)) revert ZeroAddress();
        if (maturity_ <= block.timestamp) revert InvalidMaturity();
        if (pricePerBond_ == 0 || redemptionPerBond_ < pricePerBond_) {
            revert InvalidTerms();
        }
        admin = admin_;
        maturity = maturity_;
        pricePerBond = pricePerBond_;
        redemptionPerBond = redemptionPerBond_;
    }

    /// @notice Buys `quantity` bonds at the fixed price.
    /// @param quantity Number of bonds to purchase.
    function buy(uint256 quantity) external payable nonReentrant {
        if (paused) revert SalePaused();
        if (block.timestamp >= maturity) revert SaleClosed();
        if (quantity == 0) revert ZeroQuantity();
        uint256 cost = quantity * pricePerBond;
        if (msg.value != cost) revert IncorrectPayment();

        bondBalance[msg.sender] += quantity;
        totalBonds += quantity;
        emit Bought(msg.sender, quantity, cost);
    }

    /// @notice Redeems `quantity` matured bonds for the fixed redemption value.
    /// @param quantity Number of bonds to redeem.
    function redeem(uint256 quantity) external nonReentrant {
        if (block.timestamp < maturity) revert NotMature();
        if (quantity == 0) revert ZeroQuantity();
        if (bondBalance[msg.sender] < quantity) revert InsufficientBonds();

        uint256 payout = quantity * redemptionPerBond;
        if (address(this).balance < payout) revert InsufficientReserve();

        bondBalance[msg.sender] -= quantity;
        redeemedBonds[msg.sender] += quantity;
        totalRedeemed += quantity;

        (bool ok, ) = payable(msg.sender).call{value: payout}("");
        if (!ok) revert TransferFailed();
        emit Redeemed(msg.sender, quantity, payout);
    }

    /// @notice Adds reserve funds for future redemptions.
    function fund() external payable onlyAdmin {
        if (msg.value == 0) revert ZeroQuantity();
        emit Funded(msg.sender, msg.value);
    }

    /// @notice Withdraws reserve above outstanding redemption liability.
    /// @param to Recipient of the surplus.
    /// @param amount Amount in wei to withdraw.
    function withdrawSurplus(address payable to, uint256 amount) external onlyAdmin nonReentrant {
        if (to == address(0)) revert ZeroAddress();
        if (amount == 0) revert ZeroQuantity();
        uint256 liability = outstandingLiability();
        if (address(this).balance < liability + amount) revert SurplusExceeded();
        (bool ok, ) = to.call{value: amount}("");
        if (!ok) revert TransferFailed();
        emit SurplusWithdrawn(to, amount);
    }

    /// @notice Pauses or resumes bond purchases.
    function setPaused(bool paused_) external onlyAdmin {
        paused = paused_;
        emit PauseChanged(paused_);
    }

    /// @notice Transfers administration to a new address.
    function transferAdmin(address newAdmin) external onlyAdmin {
        if (newAdmin == address(0)) revert ZeroAddress();
        address previous = admin;
        admin = newAdmin;
        emit AdminChanged(previous, newAdmin);
    }

    /// @notice Returns current bond terms.
    function terms() external view returns (Terms memory) {
        return Terms({
            maturity: maturity,
            pricePerBond: pricePerBond,
            redemptionPerBond: redemptionPerBond,
            totalBonds: totalBonds,
            totalRedeemed: totalRedeemed
        });
    }

    /// @notice Returns the number of bonds still outstanding.
    function outstandingBonds() public view returns (uint256) {
        return totalBonds - totalRedeemed;
    }

    /// @notice Returns the reserve required to redeem all outstanding bonds.
    function outstandingLiability() public view returns (uint256) {
        return outstandingBonds() * redemptionPerBond;
    }

    /// @notice Returns reserve held above outstanding liability.
    function reserveSurplus() public view returns (uint256) {
        uint256 liability = outstandingLiability();
        uint256 balance = address(this).balance;
        if (balance <= liability) return 0;
        return balance - liability;
    }

    /// @notice Returns the cost to buy `quantity` bonds.
    function quoteCost(uint256 quantity) external view returns (uint256) {
        return quantity * pricePerBond;
    }

    /// @notice Returns the payout for redeeming `quantity` bonds.
    function quotePayout(uint256 quantity) external view returns (uint256) {
        return quantity * redemptionPerBond;
    }

    /// @notice Returns whether redemption is open.
    function isMature() external view returns (bool) {
        return block.timestamp >= maturity;
    }

    /// @notice Returns seconds until maturity, or zero when mature.
    function timeToMaturity() external view returns (uint256) {
        if (block.timestamp >= maturity) return 0;
        return maturity - block.timestamp;
    }

    /// @notice Returns bond and redemption balances for `holder`.
    function positionOf(address holder) external view returns (Position memory) {
        uint256 bonds = bondBalance[holder];
        uint256 claimable = 0;
        if (block.timestamp >= maturity) {
            claimable = bonds * redemptionPerBond;
        }
        return Position({bonds: bonds, redeemed: redeemedBonds[holder], claimable: claimable});
    }
}
