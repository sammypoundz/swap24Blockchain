// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

interface IERC20 {
    function allowance(address owner, address spender) external view returns (uint256);
    function balanceOf(address owner) external view returns (uint256);
    function decimals() external view returns (uint8);
    function symbol() external view returns (string memory);

    // we'll call transfer/transferFrom via low-level call to support non-standard tokens
    function transfer(address to, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
}

contract EscrowWithFee {
    address public owner;
    address public feeRecipient;
    uint16 public feeBps; // basis points: 100 bps = 1%

    event ETHReceived(address indexed from, address indexed to, uint256 amount, uint256 fee);
    event TokenReceived(address indexed from, address indexed token, address indexed to, uint256 amount, uint256 fee);
    event FeeChanged(uint16 oldBps, uint16 newBps);
    event FeeRecipientChanged(address oldRecipient, address newRecipient);
    event OwnerChanged(address oldOwner, address newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "only owner");
        _;
    }

    constructor(address _feeRecipient, uint16 _feeBps) {
        require(_feeBps <= 10000, "feeBps too large");
        owner = msg.sender;
        feeRecipient = _feeRecipient;
        feeBps = _feeBps;
    }

    // -----------------------
    // Admin functions
    // -----------------------
    function setFeeBps(uint16 _feeBps) external onlyOwner {
        require(_feeBps <= 10000, "invalid fee");
        emit FeeChanged(feeBps, _feeBps);
        feeBps = _feeBps;
    }

    function setFeeRecipient(address _recipient) external onlyOwner {
        emit FeeRecipientChanged(feeRecipient, _recipient);
        feeRecipient = _recipient;
    }

    function transferOwnership(address _newOwner) external onlyOwner {
        require(_newOwner != address(0), "zero address");
        emit OwnerChanged(owner, _newOwner);
        owner = _newOwner;
    }

    // Owner withdraws accidentally-sent tokens or ETH
    function rescueETH(address to, uint256 amount) external onlyOwner {
        (bool ok, ) = payable(to).call{value: amount}("");
        require(ok, "rescue ETH failed");
    }

    function rescueToken(address token, address to, uint256 amount) external onlyOwner {
        _safeTokenTransfer(token, to, amount);
    }

    // -----------------------
    // ETH handling
    // -----------------------
    // User calls this to send ETH that the contract will split:
    // the contract sends (amount - fee) to `to` and fee to feeRecipient
    receive() external payable {
        revert("Use sendETHTo");
    }

    function sendETHTo(address payable to) external payable {
        require(to != address(0), "invalid recipient");
        require(msg.value > 0, "zero value");

        uint256 fee = (uint256(msg.value) * feeBps) / 10000;
        uint256 remainder = msg.value - fee;

        // send fee to feeRecipient
        if (fee > 0) {
            (bool sentFee, ) = payable(feeRecipient).call{value: fee}("");
            require(sentFee, "fee transfer failed");
        }

        // send remaining to recipient
        (bool sent, ) = to.call{value: remainder}("");
        require(sent, "recipient transfer failed");

        emit ETHReceived(msg.sender, to, remainder, fee);
    }

    // -----------------------
    // ERC20 handling
    // -----------------------
    // User must `approve` this contract for `amount` first.
    function sendTokenTo(address token, address to, uint256 amount) external {
        require(to != address(0), "invalid recipient");
        require(amount > 0, "zero amount");

        // pull tokens from sender
        _safeTokenTransferFrom(token, msg.sender, address(this), amount);

        // compute fee and remainder
        uint256 fee = (amount * feeBps) / 10000;
        uint256 remainder = amount - fee;

        // send remainder to recipient
        if (remainder > 0) {
            _safeTokenTransfer(token, to, remainder);
        }
        // send fee to feeRecipient
        if (fee > 0) {
            _safeTokenTransfer(token, feeRecipient, fee);
        }

        emit TokenReceived(msg.sender, token, to, remainder, fee);
    }

    // -----------------------
    // Internal helpers (safe token transfer using low-level call)
    // -----------------------
    function _safeTokenTransfer(address token, address to, uint256 amount) internal {
        // bytes4(keccak256("transfer(address,uint256)")) == 0xa9059cbb
        (bool ok, bytes memory data) = token.call(abi.encodeWithSelector(0xa9059cbb, to, amount));
        require(ok && (data.length == 0 || abi.decode(data, (bool))), "ERC20: transfer failed");
    }

    function _safeTokenTransferFrom(address token, address from, address to, uint256 amount) internal {
        // bytes4(keccak256("transferFrom(address,address,uint256)")) == 0x23b872dd
        (bool ok, bytes memory data) = token.call(abi.encodeWithSelector(0x23b872dd, from, to, amount));
        require(ok && (data.length == 0 || abi.decode(data, (bool))), "ERC20: transferFrom failed");
    }
}
