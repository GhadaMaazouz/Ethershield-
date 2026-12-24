// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";

/// @title SecureAdminToken
/// @notice Token avec contrôle d'accès basé sur les rôles.
contract SecureAdminToken is AccessControl {
    string public name = "SecureAdminToken";
    string public symbol = "SAT";

    uint256 public totalSupply;

    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");

    mapping(address => uint256) public balanceOf;

    event Transfer(address indexed from, address indexed to, uint256 amount);

    constructor(uint256 initialSupply) {
        // L'administrateur initial est le déployeur.
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);

        // Le déployeur peut également créer des tokens.
        _grantRole(MINTER_ROLE, msg.sender);

        totalSupply = initialSupply;
        balanceOf[msg.sender] = initialSupply;

        emit Transfer(address(0), msg.sender, initialSupply);
    }

    /// @notice Crée de nouveaux tokens.
    /// @dev Réservé aux détenteurs de MINTER_ROLE.
    function mint(address to, uint256 amount) external onlyRole(MINTER_ROLE) {
        require(to != address(0), "Adresse invalide");

        totalSupply += amount;
        balanceOf[to] += amount;

        emit Transfer(address(0), to, amount);
    }

    /// @notice Transfère des tokens à une autre adresse.
    function transfer(address to, uint256 amount) external returns (bool) {
        require(to != address(0), "Adresse invalide");
        require(balanceOf[msg.sender] >= amount, "Solde insuffisant");

        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;

        emit Transfer(msg.sender, to, amount);

        return true;
    }
}
