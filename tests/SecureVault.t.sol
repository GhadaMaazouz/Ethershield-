
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/fixed/SecureVault.sol";

contract SecureVaultReentrantAttacker {
    SecureVault public vault;

    constructor(address payable vaultAddress) {
        vault = SecureVault(vaultAddress);
    }

    function attack() external payable {
        vault.deposit{value: msg.value}();
        vault.withdraw(msg.value);
    }

    receive() external payable {
        vault.withdraw(msg.value);
    }
}

contract SecureVaultTest is Test {
    SecureVault vault;

    address alice = address(0x1111);

    function setUp() public {
        vault = new SecureVault();

        vm.deal(alice, 10 ether);

        vm.prank(alice);
        vault.deposit{value: 10 ether}();
    }

    function testNormalWithdrawalWorks() public {
        vm.prank(alice);
        vault.withdraw(3 ether);

        assertEq(vault.balances(alice), 7 ether);
        assertEq(address(vault).balance, 7 ether);
    }

    function testReentrancyAttackBlocked() public {
        SecureVaultReentrantAttacker attacker =
            new SecureVaultReentrantAttacker(payable(address(vault)));

        vm.deal(address(attacker), 1 ether);

        vm.expectRevert();
        attacker.attack{value: 1 ether}();

        assertEq(address(vault).balance, 10 ether);
        assertEq(vault.balances(alice), 10 ether);
        assertEq(vault.balances(address(attacker)), 0);
    }
}
