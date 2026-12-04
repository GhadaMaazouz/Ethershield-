// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract SecureTxOriginWallet {
    address public owner;

    constructor() payable {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Acces refuse");
        _;
    }

    receive() external payable {}

    function transferTo(
        address payable to,
        uint256 amount
    ) external onlyOwner {
        require(to != address(0), "Adresse invalide");
        require(amount > 0, "Montant nul");
        require(address(this).balance >= amount, "Solde insuffisant");

        (bool success, ) = to.call{value: amount}("");
        require(success, "Envoi echoue");
    }

    function balance() external view returns (uint256) {
        return address(this).balance;
    }
}