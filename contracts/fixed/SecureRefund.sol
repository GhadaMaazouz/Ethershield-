// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @title SecureRefund
/// @notice Remboursement individuel selon le modèle Pull Payment.
/// @dev Un investisseur qui refuse un paiement ne bloque pas les autres.
contract SecureRefund is ReentrancyGuard {
    mapping(address => uint256) public deposits;

    event Invested(address indexed investor, uint256 amount);
    event RefundClaimed(address indexed investor, uint256 amount);

    /// @notice Permet à un utilisateur de déposer des fonds.
    function invest() external payable {
        require(msg.value > 0, "Montant nul");

        deposits[msg.sender] += msg.value;

        emit Invested(msg.sender, msg.value);
    }

    /// @notice Chaque investisseur retire individuellement son dépôt.
    function claimRefund() external nonReentrant {
        uint256 amount = deposits[msg.sender];

        require(amount > 0, "Aucun remboursement disponible");

        // Checks-Effects-Interactions
        deposits[msg.sender] = 0;

        // Émettre l'événement avant l'appel externe.
        emit RefundClaimed(msg.sender, amount);

        (bool success,) = payable(msg.sender).call{value: amount}("");

        require(success, "Remboursement echoue");
    }
}
