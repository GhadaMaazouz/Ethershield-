// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title RefundAll - CONTRAT VOLONTAIREMENT VULNERABLE (labo uniquement)
/// @notice Faille : Denial of Service par echec d'appel externe (SWC-113)
contract RefundAll {
    address public owner;
    address[] public investors;
    mapping(address => uint256) public deposits;

    constructor() {
        owner = msg.sender;
    }

    function invest() external payable {
        require(msg.value > 0, "Montant nul");
        if (deposits[msg.sender] == 0) {
            investors.push(msg.sender);
        }
        deposits[msg.sender] += msg.value;
    }

    // FAILLE: boucle de "push payments". Si UN seul investisseur est un contrat
    // dont receive() fait revert, require(ok) annule toute la transaction :
    // plus personne ne peut etre rembourse (DoS). De plus, la boucle non bornee
    // peut depasser la limite de gas si la liste grandit.
    function refundAll() external {
        require(msg.sender == owner, "Owner uniquement");
        for (uint256 i = 0; i < investors.length; i++) {
            address investor = investors[i];
            uint256 amount = deposits[investor];
            deposits[investor] = 0;
            (bool ok, ) = investor.call{value: amount}("");
            require(ok, "Remboursement echoue"); // FAILLE
        }
    }

    function investorsCount() external view returns (uint256) {
        return investors.length;
    }
}

