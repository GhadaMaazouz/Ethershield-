// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/fixed/SecureReplayToken.sol";

contract SecureReplayTokenTest is Test {
    SecureReplayToken token;

    uint256 ownerPrivateKey = 0xA11CE;
    uint256 attackerPrivateKey = 0xB0B;

    address owner;
    address attacker;
    address payable alice = payable(address(0x2222));

    function setUp() public {
        owner = vm.addr(ownerPrivateKey);
        attacker = vm.addr(attackerPrivateKey);

        vm.deal(owner, 20 ether);

        vm.prank(owner);
        token = new SecureReplayToken{value: 10 ether}();
    }

    function testValidSignatureWorks() public {
        uint256 amount = 2 ether;
        uint256 nonce = token.nonces(owner);

        bytes32 digest = token.getDigest(alice, amount, nonce);

        (uint8 v, bytes32 r, bytes32 s) =
            vm.sign(ownerPrivateKey, digest);

        token.withdrawWithSignature(alice, amount, v, r, s);

        assertEq(alice.balance, 2 ether);
        assertEq(token.balance(), 8 ether);
        assertEq(token.nonces(owner), 1);
    }

    function testSignatureReplayBlocked() public {
        uint256 amount = 2 ether;
        uint256 nonce = token.nonces(owner);

        bytes32 digest = token.getDigest(alice, amount, nonce);

        (uint8 v, bytes32 r, bytes32 s) =
            vm.sign(ownerPrivateKey, digest);

        // Premier retrait autorisé
        token.withdrawWithSignature(alice, amount, v, r, s);

        // Deuxième utilisation de la même signature refusée
        vm.expectRevert(bytes("Signature invalide"));

        token.withdrawWithSignature(alice, amount, v, r, s);

        assertEq(alice.balance, 2 ether);
        assertEq(token.balance(), 8 ether);
        assertEq(token.nonces(owner), 1);
    }

    function testUnauthorizedSignatureBlocked() public {
        uint256 amount = 2 ether;
        uint256 nonce = token.nonces(owner);

        bytes32 digest = token.getDigest(alice, amount, nonce);

        // Signature créée par l'attaquant
        (uint8 v, bytes32 r, bytes32 s) =
            vm.sign(attackerPrivateKey, digest);

        vm.expectRevert(bytes("Signature invalide"));

        token.withdrawWithSignature(alice, amount, v, r, s);

        assertEq(token.balance(), 10 ether);
        assertEq(alice.balance, 0);
        assertEq(token.nonces(owner), 0);
    }
}