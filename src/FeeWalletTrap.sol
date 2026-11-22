// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {FixtureERC20} from "./FixtureERC20.sol";

interface IV2Router {
    function swapExactTokensForETHSupportingFeeOnTransferTokens(uint256, uint256, address[] calldata, address, uint256) external;
}

/// @notice TEST FIXTURE: only for local forks. A 5% buy tax kept in tokens; every sale first
/// swaps the collected tax to native coin for a fee wallet, as classic tax tokens do. The swap
/// fails when that wallet refuses the coin, and the sale with it: the wallet's owner can freeze
/// trading by giving it code (EIP-7702), the trap seen live in Oct 2026.
contract FeeWalletTrap is FixtureERC20 {
    address public constant feeWallet = address(0xFee0000000000000000000000000000000000001);
    bool private swapping;

    constructor() FixtureERC20("FeeWalletTrap", "FEEW") {}

    function _update(address from, address to, uint256 amount) internal override {
        if (from == pair && to != address(this)) {
            uint256 fee = amount / 20;
            super._update(from, address(this), fee);
            amount -= fee;
        } else if (to == pair && from != address(this) && !swapping && balanceOf[address(this)] > 0) {
            swapping = true;
            _swapTax();
            swapping = false;
        }
        super._update(from, to, amount);
    }

    function _swapTax() private {
        (address router, address wrapped) = _market();
        uint256 held = balanceOf[address(this)];
        allowance[address(this)][router] = held;
        address[] memory path = new address[](2);
        path[0] = address(this);
        path[1] = wrapped;
        IV2Router(router).swapExactTokensForETHSupportingFeeOnTransferTokens(held, 0, path, feeWallet, block.timestamp);
    }

    /// PancakeSwap V2 router and WBNB: BSC testnet when chain id is 97, otherwise BSC mainnet.
    function _market() private view returns (address router, address wrapped) {
        if (block.chainid == 97) return (0xD99D1c33F9fC3444f8101754aBC46c52416550D1, 0xae13d989daC2f0dEbFf460aC112a837C89BAa7cd);
        return (0x10ED43C718714eb63d5aA57B78B54704E256024E, 0xbb4CdB9CBd36B01bD1cBaEBF2De08d9173bc095c);
    }
}
