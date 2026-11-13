// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {SecureVault} from "../../contracts/fixed/SecureVault.sol";

interface ISecureVault {
    function deposit() external payable;
    function withdraw() external;
}

// Attaquant de laboratoire : meme technique que contre VulnerableVault
contract TestAttacker {
    ISecureVault public vault;

    constructor(address _vault) {
        vault = ISecureVault(_vault);
    }

    function attack() external payable {
        vault.deposit{value: msg.value}();
        vault.withdraw();
    }

    receive() external payable {
        if (address(vault).balance >= 1 ether) {
            vault.withdraw();
        }
    }
}

contract SecureVaultTest is Test {
    SecureVault vault;
    TestAttacker attacker;

    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address hacker = makeAddr("hacker");

    function setUp() public {
        vault = new SecureVault();
        attacker = new TestAttacker(address(vault));

        vm.deal(alice, 5 ether);
        vm.deal(bob, 5 ether);
        vm.deal(hacker, 1 ether);

        vm.prank(alice);
        vault.deposit{value: 5 ether}();
        vm.prank(bob);
        vault.deposit{value: 5 ether}();
    }

    // 1. L'attaque de reentrancy ECHOUE
    function test_ReentrancyAttackFails() public {
        vm.prank(hacker);
        vm.expectRevert();
        attacker.attack{value: 1 ether}();
    }

    // 2. Les fonds d'Alice et Bob sont intacts apres l'attaque
    function test_FundsSafeAfterAttack() public {
        vm.prank(hacker);
        vm.expectRevert();
        attacker.attack{value: 1 ether}();

        assertEq(vault.vaultBalance(), 10 ether);
        assertEq(vault.balances(alice), 5 ether);
        assertEq(vault.balances(bob), 5 ether);
        assertEq(hacker.balance, 1 ether);
    }

    // 3. Un retrait normal fonctionne
    function test_NormalWithdraw() public {
        vm.prank(alice);
        vault.withdraw();

        assertEq(alice.balance, 5 ether);
        assertEq(vault.balances(alice), 0);
        assertEq(vault.vaultBalance(), 5 ether);
    }

    // 4. Pas de double retrait
    function test_CannotWithdrawTwice() public {
        vm.startPrank(alice);
        vault.withdraw();
        vm.expectRevert("Nothing to withdraw");
        vault.withdraw();
        vm.stopPrank();
    }

    // 5. Fuzzing : tout depot peut etre retire integralement
    function testFuzz_DepositThenWithdraw(uint96 amount) public {
        vm.assume(amount > 0);
        address user = makeAddr("user");
        vm.deal(user, amount);

        vm.startPrank(user);
        vault.deposit{value: amount}();
        vault.withdraw();
        vm.stopPrank();

        assertEq(user.balance, amount);
        assertEq(vault.balances(user), 0);
    }
}
