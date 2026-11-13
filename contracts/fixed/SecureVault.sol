// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

// VERSION CORRIGEE de VulnerableVault
// Defense 1 : Checks-Effects-Interactions (solde mis a 0 AVANT l'envoi)
// Defense 2 : ReentrancyGuard (nonReentrant)
contract SecureVault is ReentrancyGuard {
    mapping(address => uint256) public balances;

    function deposit() external payable {
        balances[msg.sender] += msg.value;
    }

    function withdraw() external nonReentrant {
        // CHECKS
        uint256 amount = balances[msg.sender];
        require(amount > 0, "Nothing to withdraw");

        // EFFECTS : mise a jour AVANT l'appel externe
        balances[msg.sender] = 0;

        // INTERACTIONS
        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "Transfer failed");
    }

    function vaultBalance() external view returns (uint256) {
        return address(this).balance;
    }
}
