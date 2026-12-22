// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title TxOriginWallet - CONTRAT VOLONTAIREMENT VULNERABLE (labo uniquement)
/// @notice Faille : authentification par tx.origin (SWC-115)
contract TxOriginWallet {
    address public owner;

    constructor() payable {
        owner = msg.sender;
    }

    receive() external payable {}

    function transferTo(address payable to, uint256 amount) external {
        // FAILLE: tx.origin est l'EOA initiale de la transaction. Si l'owner
        // appelle un contrat malveillant, celui-ci peut appeler ce wallet
        // et tx.origin vaudra toujours owner.
        require(tx.origin == owner, "Non autorise");
        (bool ok, ) = to.call{value: amount}("");
        require(ok, "Envoi echoue");
    }

    function balance() external view returns (uint256) {
        return address(this).balance;
    }
}

