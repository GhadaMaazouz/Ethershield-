// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/StdInvariant.sol";
import {SecureVault} from "../../contracts/fixed/SecureVault.sol";

// Handler : simule les depots et les retraits
contract VaultHandler is Test {
    SecureVault public vault;

    // Montant total que le vault doit encore aux deposants
    uint256 public ghostLiabilities;

    constructor(SecureVault _vault) {
        vault = _vault;
    }

    function deposit(uint96 rawAmount) external {
        uint256 amount = bound(uint256(rawAmount), 1, 10 ether);

        // Fournir des ETH au Handler pour effectuer le depot
        vm.deal(address(this), amount);

        vault.deposit{value: amount}();

        ghostLiabilities += amount;
    }

    function withdraw() external {
        if (ghostLiabilities == 0) {
            return;
        }

        vault.withdraw();

        ghostLiabilities = 0;
    }

    receive() external payable {}
}

// Tests d'invariants
contract SecureVaultInvariantTest is StdInvariant, Test {
    SecureVault public vault;
    VaultHandler public handler;

    function setUp() public {
        vault = new SecureVault();
        handler = new VaultHandler(vault);

        // Le fuzzer cible les fonctions du Handler
        targetContract(address(handler));
    }

    // INVARIANT : les fonds du vault couvrent exactement ses dettes
    function invariant_VaultBalanceEqualsLiabilities() public view {
        assertEq(
            vault.vaultBalance(),
            handler.ghostLiabilities(),
            "Vault balance does not match outstanding liabilities"
        );
    }
}