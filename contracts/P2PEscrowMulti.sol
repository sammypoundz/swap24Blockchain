// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/// @notice Minimal ERC20 interface (only what we need)
interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
}

/// @title P2PEscrowMulti
/// @notice Escrow contract for P2P trades supporting ETH and any ERC20 token.
///         Model A: seller funds escrow directly from their wallet (approve+fund for ERC20).
contract P2PEscrowMulti {
    address public owner;
    address public arbitrator;

    enum Status { Open, Funded, Locked, Released, Cancelled, Disputed, Resolved }

    struct Trade {
        address seller;
        address buyer;     // set when buyer accepts
        address token;     // token contract, address(0) => ETH
        uint256 amount;    // token amount in smallest unit or wei for ETH
        Status status;
        uint256 createdAt;
    }

    Trade[] public trades;

    // Reentrancy guard
    uint256 private _locked = 1;
    modifier nonReentrant() {
        require(_locked == 1, "reentrant");
        _locked = 2;
        _;
        _locked = 1;
    }

    event TradeCreated(uint256 indexed tradeId, address indexed seller, address token, uint256 amount);
    event TradeFunded(uint256 indexed tradeId, address indexed seller, address token, uint256 amount);
    event TradeAccepted(uint256 indexed tradeId, address indexed buyer);
    event TradeReleased(uint256 indexed tradeId, address indexed to);
    event TradeCancelled(uint256 indexed tradeId);
    event TradeDisputed(uint256 indexed tradeId, address indexed by);
    event TradeResolved(uint256 indexed tradeId, address indexed to, uint256 amount);
    event ArbitratorChanged(address indexed oldArbitrator, address indexed newArbitrator);

    modifier onlyOwner() {
        require(msg.sender == owner, "only owner");
        _;
    }

    modifier onlyArbitrator() {
        require(msg.sender == arbitrator, "only arbitrator");
        _;
    }

    constructor(address _arbitrator) {
        owner = msg.sender;
        arbitrator = _arbitrator;
    }

    /// @notice change arbitrator (owner only)
    function setArbitrator(address _arb) external onlyOwner {
        emit ArbitratorChanged(arbitrator, _arb);
        arbitrator = _arb;
    }

    /// @notice Create a trade. If token == address(0) seller will fund with ETH (via fundTrade payable)
    function createTrade(address token, uint256 amount) external returns (uint256) {
        require(amount > 0, "amount must be > 0");
        trades.push(Trade({
            seller: msg.sender,
            buyer: address(0),
            token: token,
            amount: amount,
            status: Status.Open,
            createdAt: block.timestamp
        }));
        uint256 id = trades.length - 1;
        emit TradeCreated(id, msg.sender, token, amount);
        return id;
    }

    /// @notice Fund a trade. For ERC20: seller must approve this contract then call fundTrade(tradeId).
    ///         For ETH: send value equal to amount.
    function fundTrade(uint256 tradeId) external payable nonReentrant {
        require(tradeId < trades.length, "invalid trade");
        Trade storage t = trades[tradeId];
        require(t.seller == msg.sender, "only seller");
        require(t.status == Status.Open, "trade not open");

        if (t.token == address(0)) {
            // ETH path
            require(msg.value == t.amount, "incorrect ETH value");
            // ETH is now held by contract
        } else {
            // ERC-20 path: pull tokens from seller (seller must have approved)
            bool ok = IERC20(t.token).transferFrom(msg.sender, address(this), t.amount);
            require(ok, "erc20 transferFrom failed");
        }

        t.status = Status.Funded;
        emit TradeFunded(tradeId, msg.sender, t.token, t.amount);
    }

    /// @notice Buyer accepts a funded trade (marks the buyer and locks trade)
    function acceptTrade(uint256 tradeId) external {
        require(tradeId < trades.length, "invalid trade");
        Trade storage t = trades[tradeId];
        require(t.status == Status.Funded, "not funded");
        require(msg.sender != t.seller, "seller cannot accept");
        t.buyer = msg.sender;
        t.status = Status.Locked;
        emit TradeAccepted(tradeId, msg.sender);
    }

    /// @notice Seller releases funds to the buyer after off-chain confirmation
    function releaseToBuyer(uint256 tradeId) external nonReentrant {
        require(tradeId < trades.length, "invalid trade");
        Trade storage t = trades[tradeId];
        require(t.status == Status.Locked, "trade not locked");
        require(msg.sender == t.seller, "only seller");
        require(t.buyer != address(0), "no buyer");

        if (t.token == address(0)) {
            // ETH
            (bool s, ) = t.buyer.call{value: t.amount}("");
            require(s, "eth transfer failed");
        } else {
            bool ok = IERC20(t.token).transfer(t.buyer, t.amount);
            require(ok, "erc20 transfer failed");
        }

        t.status = Status.Released;
        emit TradeReleased(tradeId, t.buyer);
    }

    /// @notice Seller cancels an OPEN trade or refunds themselves if FUNDED and no buyer accepted.
    function cancelTrade(uint256 tradeId) external nonReentrant {
        require(tradeId < trades.length, "invalid trade");
        Trade storage t = trades[tradeId];

        if (t.status == Status.Open) {
            require(t.seller == msg.sender, "only seller");
            t.status = Status.Cancelled;
            emit TradeCancelled(tradeId);
            return;
        }

        if (t.status == Status.Funded) {
            require(t.seller == msg.sender, "only seller");
            // refund seller
            if (t.token == address(0)) {
                (bool s, ) = t.seller.call{value: t.amount}("");
                require(s, "refund eth failed");
            } else {
                bool ok = IERC20(t.token).transfer(t.seller, t.amount);
                require(ok, "refund erc20 failed");
            }
            t.status = Status.Cancelled;
            emit TradeCancelled(tradeId);
            return;
        }

        revert("cannot cancel in current state");
    }

    /// @notice Either party raises a dispute if trade is locked
    function disputeTrade(uint256 tradeId) external {
        require(tradeId < trades.length, "invalid trade");
        Trade storage t = trades[tradeId];
        require(t.status == Status.Locked, "not locked");
        require(msg.sender == t.seller || msg.sender == t.buyer, "only parties");
        t.status = Status.Disputed;
        emit TradeDisputed(tradeId, msg.sender);
    }

    /// @notice Arbitrator resolves: if releaseToBuyer true tokens go to buyer, else refunded to seller
    function resolveDispute(uint256 tradeId, bool releaseToBuyer) external onlyArbitrator nonReentrant {
        require(tradeId < trades.length, "invalid trade");
        Trade storage t = trades[tradeId];
        require(t.status == Status.Disputed, "not disputed");

        address to = releaseToBuyer ? t.buyer : t.seller;
        require(to != address(0), "invalid to");

        if (t.token == address(0)) {
            (bool s, ) = to.call{value: t.amount}("");
            require(s, "eth transfer failed");
        } else {
            bool ok = IERC20(t.token).transfer(to, t.amount);
            require(ok, "erc20 transfer failed");
        }

        t.status = Status.Resolved;
        emit TradeResolved(tradeId, to, t.amount);
    }

    /// @notice helper: how many trades
    function tradesCount() external view returns (uint256) {
        return trades.length;
    }

    /// @notice view a trade
    function getTrade(uint256 tradeId) external view returns (Trade memory) {
        require(tradeId < trades.length, "invalid trade");
        return trades[tradeId];
    }

    /// @notice owner rescue tokens (emergency)
    function rescueTokens(address token, uint256 amount, address to) external onlyOwner nonReentrant {
        require(to != address(0), "invalid to");
        if (token == address(0)) {
            (bool s, ) = to.call{value: amount}("");
            require(s, "eth rescue failed");
        } else {
            bool ok = IERC20(token).transfer(to, amount);
            require(ok, "erc20 rescue failed");
        }
    }
}
