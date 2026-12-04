
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract SecureAdminToken {
    string public name = "SecureAdminToken";
    string public symbol = "SAT";

    address public owner;
    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;

    event OwnerChanged(address indexed oldOwner, address indexed newOwner);
    event Transfer(address indexed from, address indexed to, uint256 amount);

    modifier onlyOwner() {
        require(msg.sender == owner, "Acces refuse");
        _;
    }

    constructor(uint256 initialSupply) {
        owner = msg.sender;
        totalSupply = initialSupply;
        balanceOf[msg.sender] = initialSupply;
    }

    function setOwner(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Adresse invalide");

        emit OwnerChanged(owner, newOwner);
        owner = newOwner;
    }

    function mint(address to, uint256 amount) external onlyOwner {
        require(to != address(0), "Adresse invalide");

        totalSupply += amount;
        balanceOf[to] += amount;

        emit Transfer(address(0), to, amount);
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(to != address(0), "Adresse invalide");
        require(balanceOf[msg.sender] >= amount, "Solde insuffisant");

        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;

        emit Transfer(msg.sender, to, amount);
        return true;
    }
}
