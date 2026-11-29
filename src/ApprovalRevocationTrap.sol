// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./FixtureERC20.sol";

/// @notice TEST FIXTURE: local forks only.
contract ApprovalRevocationTrap is FixtureERC20 {
    constructor() FixtureERC20("ApprovalRevocation trap", "DISPATCH") {
        address logic = address(new ApprovalRevocationLogic());
        bytes32 slot = bytes32(uint256(keccak256("eip1967.proxy.implementation")) - 1);
        assembly {
            sstore(slot, logic)
        }
        // Base methods are non-virtual: use a delegate runtime preserving base-initialized storage.
        bytes memory runtime = type(ApprovalRevocationRuntime).runtimeCode;
        assembly {
            return(add(runtime, 32), mload(runtime))
        }
    }

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
    }
}

contract ApprovalRevocationLogic is FixtureERC20 {
    constructor() FixtureERC20("Logic", "LOGIC") {}

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
    }
}

contract ApprovalRevocationRuntime {
    fallback(bytes calldata input) external payable returns (bytes memory) {
        if (msg.sig == bytes4(keccak256("approve(address,uint256)"))) {
            (, uint256 amount) = abi.decode(input[4:], (address, uint256));
            if (amount == 0) return abi.encode(true);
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
