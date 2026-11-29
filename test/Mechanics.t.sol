// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Base, IERC20, Vm} from "./Base.sol";
import {SelfTransferFeeTrap} from "../src/SelfTransferFeeTrap.sol";
import {UnauthorizedBurnTrap} from "../src/UnauthorizedBurnTrap.sol";
import {WalletTransferTaxTrap} from "../src/WalletTransferTaxTrap.sol";
import {MintOnSellTrap} from "../src/MintOnSellTrap.sol";
import {AllowanceEnforcementTrap} from "../src/AllowanceEnforcementTrap.sol";
import {ApprovalRevocationTrap} from "../src/ApprovalRevocationTrap.sol";

// Broken or hostile ERC-20 mechanics. Buying and selling look normal; the damage shows in
// transfers, approvals, events and the supply, which a check of what a trade pays never sees.
contract MechanicsTest is Base {
    uint256 constant AMT = 1_000 ether;

    function funded(address token) internal returns (address t) {
        t = token;
        mustBuy(alice, t);
    }

    // Sending tokens to yourself burns half.
    function test_SelfTransferFeeTrap() public {
        asDeployer();
        address t = funded(launch(address(new SelfTransferFeeTrap())));
        uint256 before = bal(t, alice);
        mustCall(alice, t, abi.encodeCall(IERC20.transfer, (alice, AMT)));
        require(before - bal(t, alice) == AMT / 2, "half of a self transfer should vanish");
    }

    // Anyone can burn anyone's tokens.
    function test_UnauthorizedBurnTrap() public {
        asDeployer();
        address t = funded(launch(address(new UnauthorizedBurnTrap())));
        mustCall(bob, t, abi.encodeWithSignature("burnFrom(address,uint256)", alice, bal(t, alice)));
        require(bal(t, alice) == 0, "alice should have lost everything");
    }

    // A wallet transfer loses half to a tax.
    function test_WalletTransferTaxTrap() public {
        asDeployer();
        address t = funded(launch(address(new WalletTransferTaxTrap())));
        mustCall(alice, t, abi.encodeCall(IERC20.transfer, (bob, AMT)));
        require(bal(t, bob) == AMT / 2, "recipient should get half");
    }

    // Each sell mints half the sold amount to the owner, diluting everyone else.
    function test_MintOnSellTrap() public {
        asDeployer();
        address t = launch(address(new MintOnSellTrap()));
        uint256 got = mustBuy(alice, t);
        uint256 supply = IERC20(t).totalSupply();
        mustSell(alice, t, got);
        require(IERC20(t).totalSupply() - supply == got / 2, "a sell should mint half its size");
    }

    // A spender needs no approval at all: transferFrom writes its own allowance first.
    function test_AllowanceEnforcementTrap() public {
        asDeployer();
        address t = funded(launch(address(new AllowanceEnforcementTrap())));
        require(IERC20(t).allowance(alice, bob) == 0, "no approval given");
        mustCall(bob, t, abi.encodeCall(IERC20.transferFrom, (alice, bob, AMT)));
        require(bal(t, bob) == AMT, "bob took tokens without an approval");
    }

    // approve(spender, 0) does nothing, so a granted allowance can never be revoked.
    function test_ApprovalRevocationTrap() public {
        asDeployer();
        address t = funded(launch(address(new ApprovalRevocationTrap())));
        mustCall(alice, t, abi.encodeCall(IERC20.approve, (bob, AMT)));
        mustCall(alice, t, abi.encodeCall(IERC20.approve, (bob, 0)));
        require(IERC20(t).allowance(alice, bob) == AMT, "revoke should have no effect");
    }
}
