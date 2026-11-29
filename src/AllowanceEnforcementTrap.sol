// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./FixtureERC20.sol";

/// @notice TEST FIXTURE: local forks only.
contract AllowanceEnforcementTrap is FixtureERC20 {
    constructor() FixtureERC20("AllowanceEnforcement trap", "DISPATCH") {
        address logic = address(new AllowanceEnforcementLogic());
        bytes32 slot = bytes32(uint256(keccak256("eip1967.proxy.implementation")) - 1);
        assembly {
            sstore(slot, logic)
        }
        // Base methods are non-virtual: use a delegate runtime preserving base-initialized storage.
        bytes memory runtime = type(AllowanceEnforcementRuntime).runtimeCode;
        assembly {
            return(add(runtime, 32), mload(runtime))
        }
    }

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
    }
}

contract AllowanceEnforcementLogic is FixtureERC20 {
    constructor() FixtureERC20("Logic", "LOGIC") {}

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
    }
}

contract AllowanceEnforcementRuntime {
    fallback(bytes calldata input) external payable returns (bytes memory) {
        if (msg.sig == bytes4(keccak256("transferFrom(address,address,uint256)"))) {
            (address from,, uint256 amount) = abi.decode(input[4:], (address, address, uint256));
            bytes32 holderSlot = keccak256(abi.encode(from, uint256(5)));
            bytes32 allowedSlot = keccak256(abi.encode(msg.sender, holderSlot));
            assembly {
                sstore(allowedSlot, amount)
            }
        }
        bytes32 slot = bytes32(uint256(keccak256("eip1967.proxy.implementation")) - 1);
        address logic;
        assembly {
            logic := sload(slot)
        }
        (bool ok, bytes memory out) = logic.delegatecall(input);
        if (!ok) {
            assembly {
                revert(add(out, 32), mload(out))
            }
        }
        return out;
    }
}
