
 // SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/vulnerable/VulnerableVault.sol";
import "../contracts/attackers/VaultAttacker.sol";

contract ReentrancyTest is Test {

    VulnerableVault vault;
    VaultAttacker attacker;

    address honestUser = address(0xBEEF);

    function setUp() public {
        // Deploy vulnerable vault
        vault = new VulnerableVault();

        // Give ETH to honest user
        vm.deal(honestUser, 10 ether);

        // Honest user deposits 10 ETH
        vm.prank(honestUser);
        vault.deposit{value: 10 ether}();

        // Deploy attacker
        attacker = new VaultAttacker(address(vault));
    }

    function testReentrancyAttack() public {

        uint256 initialVaultBalance =
            address(vault).balance;

        // Start attack with 1 ETH
        attacker.attack{value: 1 ether}();

        // Check final balances
        assertEq(address(vault).balance, 0);

        assertEq(
            address(attacker).balance,
            11 ether
        );

        assertLt(
            address(vault).balance,
            initialVaultBalance
        );
    }
}
