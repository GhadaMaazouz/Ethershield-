
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/fixed/SecureReplayToken.sol";
import "../contracts/attackers/ReplayReentrancyAttacker.sol";

contract SecureReplayTokenTest is Test {
    SecureReplayToken token;

    uint256 ownerPrivateKey = 0xA11CE;
    uint256 attackerPrivateKey = 0xB0B;

    address owner;
    address attacker;
    address payable alice = payable(address(0x2222));

    uint256 deadline;

    function setUp() public {
        owner = vm.addr(ownerPrivateKey);
        attacker = vm.addr(attackerPrivateKey);

        vm.deal(owner, 20 ether);

        vm.prank(owner);
        token = new SecureReplayToken{value: 10 ether}();

        deadline = block.timestamp + 1 days;
    }

    // Générer une signature EIP-712
    function signWithdrawal(
        uint256 privateKey,
        address to,
        uint256 amount,
        uint256 nonce,
        uint256 signatureDeadline
    ) internal view returns (bytes memory) {
        bytes32 digest = token.getDigest(
            to,
            amount,
            nonce,
            signatureDeadline
        );

        (uint8 v, bytes32 r, bytes32 s) =
            vm.sign(privateKey, digest);

        return abi.encodePacked(r, s, v);
    }

    // TEST 1 : Une signature valide permet le retrait
    function testValidSignatureWorks() public {
        uint256 amount = 2 ether;
        uint256 nonce = token.nonces(owner);

        bytes memory signature = signWithdrawal(
            ownerPrivateKey,
            alice,
            amount,
            nonce,
            deadline
        );

        token.withdrawWithSignature(
            alice,
            amount,
            deadline,
            signature
        );

        assertEq(alice.balance, amount);
        assertEq(token.balance(), 8 ether);
        assertEq(token.nonces(owner), 1);
    }

    // TEST 2 : Une signature déjà utilisée ne peut pas être rejouée
    function testSignatureReplayBlocked() public {
        uint256 amount = 2 ether;
        uint256 nonce = token.nonces(owner);

        bytes memory signature = signWithdrawal(
            ownerPrivateKey,
            alice,
            amount,
            nonce,
            deadline
        );

        // Premier retrait autorisé
        token.withdrawWithSignature(
            alice,
            amount,
            deadline,
            signature
        );

        // Deuxième utilisation de la même signature refusée
        vm.expectRevert(bytes("Signature invalide"));

        token.withdrawWithSignature(
            alice,
            amount,
            deadline,
            signature
        );

        assertEq(alice.balance, amount);
        assertEq(token.balance(), 8 ether);
        assertEq(token.nonces(owner), 1);
    }

    // TEST 3 : Une signature créée par un attaquant est refusée
    function testUnauthorizedSignatureBlocked() public {
        uint256 amount = 2 ether;
        uint256 nonce = token.nonces(owner);

        bytes memory signature = signWithdrawal(
            attackerPrivateKey,
            alice,
            amount,
            nonce,
            deadline
        );

        vm.expectRevert(bytes("Signature invalide"));

        token.withdrawWithSignature(
            alice,
            amount,
            deadline,
            signature
        );

        assertEq(token.balance(), 10 ether);
        assertEq(alice.balance, 0);
        assertEq(token.nonces(owner), 0);
    }

    // TEST 4 : Une signature expirée est refusée
    function testExpiredSignatureBlocked() public {
        uint256 amount = 2 ether;
        uint256 expiredDeadline = block.timestamp + 1 hours;
        uint256 nonce = token.nonces(owner);

        bytes memory signature = signWithdrawal(
            ownerPrivateKey,
            alice,
            amount,
            nonce,
            expiredDeadline
        );

        // Avancer le temps au-delà de la date d'expiration
        vm.warp(expiredDeadline + 1);

        vm.expectRevert(bytes("Signature expiree"));

        token.withdrawWithSignature(
            alice,
            amount,
            expiredDeadline,
            signature
        );

        assertEq(token.balance(), 10 ether);
        assertEq(alice.balance, 0);
        assertEq(token.nonces(owner), 0);
    }

    // TEST 5 : Une attaque par réentrance est bloquée
    function testReentrancyBlocked() public {
        ReplayReentrancyAttacker attackerContract =
            new ReplayReentrancyAttacker(token);

        uint256 amount = 2 ether;
        uint256 nonce = token.nonces(owner);

        // Le propriétaire signe un retrait vers le contrat attaquant
        bytes memory signature = signWithdrawal(
            ownerPrivateKey,
            address(attackerContract),
            amount,
            nonce,
            deadline
        );

        // L'attaquant tente le retrait et la réentrance
        attackerContract.attack(
            amount,
            deadline,
            signature
        );

        // Le premier transfert est autorisé
        assertEq(address(attackerContract).balance, amount);

        // Le deuxième retrait est bloqué
        assertFalse(attackerContract.reentrySucceeded());

        // Les fonds restants sont protégés
        assertEq(token.balance(), 8 ether);

        // Le nonce n'est consommé qu'une fois
        assertEq(token.nonces(owner), 1);
    }

    // Signature du contrat A refusee par le contrat B
    function testOtherContractBlocked() public {
        bytes memory signature = signWithdrawal(ownerPrivateKey, alice, 2 ether, 0, deadline);
        vm.prank(owner);
        SecureReplayToken other = new SecureReplayToken{value: 10 ether}();

        vm.expectRevert(bytes("Signature invalide"));
        other.withdrawWithSignature(alice, 2 ether, deadline, signature);
    }

    // Signature refusee sur une autre chaine
    function testOtherChainBlocked() public {
        bytes memory signature = signWithdrawal(ownerPrivateKey, alice, 2 ether, 0, deadline);
        vm.chainId(999);

        vm.expectRevert(bytes("Signature invalide"));
        token.withdrawWithSignature(alice, 2 ether, deadline, signature);
    }
}
