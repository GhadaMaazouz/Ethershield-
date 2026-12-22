
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "../fixed/SecureReplayToken.sol";

contract ReplayReentrancyAttacker {
    SecureReplayToken public token;

    uint256 private attackAmount;
    uint256 private attackDeadline;
    bytes private attackSignature;

    bool public reentrySucceeded;

    constructor(SecureReplayToken _token) {
        token = _token;
    }

    function attack(
        uint256 amount,
        uint256 deadline,
        bytes calldata signature
    ) external {
        attackAmount = amount;
        attackDeadline = deadline;
        attackSignature = signature;

        token.withdrawWithSignature(
            payable(address(this)),
            amount,
            deadline,
            signature
        );
    }

    receive() external payable {
        (bool success, ) = address(token).call(
            abi.encodeWithSelector(
                token.withdrawWithSignature.selector,
                payable(address(this)),
                attackAmount,
                attackDeadline,
                attackSignature
            )
        );

        reentrySucceeded = success;
    }
}
