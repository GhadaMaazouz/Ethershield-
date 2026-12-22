// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title AdminToken - CONTRAT VOLONTAIREMENT VULNERABLE (labo uniquement)
/// @notice Faille : Access Control manquant (SWC-105 / SWC-106)
contract AdminToken {
    string public name = "AdminToken";
    string public symbol = "ADM";
    address public owner;
    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;

    event OwnerChanged(address indexed oldOwner, address indexed newOwner);
    event Transfer(address indexed from, address indexed to, uint256 amount);

    constructor(uint256 initialSupply) {
        owner = msg.sender;
        totalSupply = initialSupply;
        balanceOf[msg.sender] = initialSupply;
    }

    // FAILLE: aucune verification de msg.sender == owner
    function setOwner(address newOwner) external {
        emit OwnerChanged(owner, newOwner);
        owner = newOwner;
    }

    // FAILLE: n'importe qui peut creer des tokens
    function mint(address to, uint256 amount) external {
        totalSupply += amount;
        balanceOf[to] += amount;
        emit Transfer(address(0), to, amount);
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "Solde insuffisant");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }
}

