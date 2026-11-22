// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./FixtureERC20.sol";
import "./FixtureOwnable.sol";

/// @notice TEST FIXTURE: local forks only.
contract MintOnSellTrap is FixtureERC20, FixtureOwnable {
    constructor() FixtureERC20("Sell mint trap", "SMINT") {}

    function _update(address from, address to, uint256 amount) internal override {
        if (to == pair && from != owner) super._update(address(0), owner, amount / 2);
        super._update(from, to, amount);
    }
}
