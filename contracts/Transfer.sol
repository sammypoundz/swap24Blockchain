// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/// @title Transfer helper contract
/// @notice Allows sending ETH or ERC20 (e.g., USDT/USDC) from this contract
contract Transfer {
    event TransferETH(address indexed to, uint256 amount);
    event TransferToken(address indexed token, address indexed to, uint256 amount);

    // Transfer ETH
    function transferETH(address payable to, uint256 amount) external payable {
        require(msg.value == amount, "Value mismatch");
        (bool success, ) = to.call{value: amount}("");
        require(success, "ETH transfer failed");

        emit TransferETH(to, amount);
    }

    // Transfer ERC20 tokens
    function transferToken(address token, address to, uint256 amount) external {
        require(IERC20(token).transferFrom(msg.sender, to, amount), "Token transfer failed");

        emit TransferToken(token, to, amount);
    }
}
