// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/fixed/SecureTxOriginWallet.sol";

interface ISecureWallet {
    function transferTo(address payable to, uint256 amount) external;
}

contract SecureWalletAttacker {
    ISecureWallet public wallet;
    address payable public attacker;

    constructor(address payable walletAddress) {
        wallet = ISecureWallet(walletAddress);
        attacker = payable(msg.sender);
    }

    function attack() external {
        uint256 amount = address(address(wallet)).balance;
        wallet.transferTo(attacker, amount);
    }
}

contract SecureTxOriginTest is Test {
    SecureTxOriginWallet wallet;

    address owner = address(0x1111);
    address alice = address(0x2222);
    address attacker = address(0x3333);

    function setUp() public {
        vm.deal(owner, 20 ether);

        vm.prank(owner);
        wallet = new SecureTxOriginWallet{value: 10 ether}();
    }

    function testOwnerCanTransfer() public {
        vm.prank(owner);
        wallet.transferTo(payable(alice), 2 ether);

        assertEq(alice.balance, 2 ether);
        assertEq(wallet.balance(), 8 ether);
    }

    function testUnauthorizedTransferBlocked() public {
        vm.prank(attacker);
        vm.expectRevert(bytes("Acces refuse"));
        wallet.transferTo(payable(attacker), 2 ether);

        assertEq(wallet.balance(), 10 ether);
    }

    function testTxOriginAttackBlocked() public {
        vm.prank(attacker);
        SecureWalletAttacker malicious =
            new SecureWalletAttacker(payable(address(wallet)));

        // tx.origin = owner, mais msg.sender du wallet = contrat malveillant
        vm.prank(owner, owner);
        vm.expectRevert(bytes("Acces refuse"));
        malicious.attack();

        assertEq(wallet.balance(), 10 ether);
        assertEq(attacker.balance, 0);
    }
}