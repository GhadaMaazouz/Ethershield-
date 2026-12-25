
 // SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/vulnerable/RefundAll.sol";
import "../contracts/attackers/RefundAttacker.sol";

contract DoSTest is Test {
    RefundAll refund;
    RefundAttacker maliciousInvestor;

    address owner = address(0x1111);
    address alice = address(0x2222);
    address attacker = address(0x3333);

    function setUp() public {
        vm.prank(owner);
        refund = new RefundAll();

        vm.deal(alice, 2 ether);
        vm.deal(attacker, 2 ether);

        // Alice investit en premier
        vm.prank(alice);
        refund.invest{value: 1 ether}();

        // Déploiement de l'investisseur malveillant
        vm.prank(attacker);
        maliciousInvestor = new RefundAttacker();

        // Le contrat malveillant investit en deuxième
        vm.prank(attacker);
        maliciousInvestor.invest{value: 1 ether}(address(refund));
    }

    function testDenialOfServiceAttack() public {
        assertEq(refund.investorsCount(), 2);
        assertEq(refund.deposits(alice), 1 ether);
        assertEq(refund.deposits(address(maliciousInvestor)), 1 ether);

        // Le remboursement global échoue à cause de l'investisseur malveillant
        vm.expectRevert(bytes("Remboursement echoue"));
        vm.prank(owner);
        refund.refundAll();

        // La transaction ayant été annulée, Alice n'a pas été remboursée
        assertEq(alice.balance, 1 ether);
        assertEq(refund.deposits(alice), 1 ether);

        // Les fonds sont toujours bloqués dans le contrat
        assertEq(address(refund).balance, 2 ether);
    }

    // Controle : sans l'attaquant, le remboursement fonctionne
    function testRefundWorksWithoutAttacker() public {
        vm.prank(owner);
        RefundAll clean = new RefundAll();
        vm.prank(alice);
        clean.invest{value: 1 ether}();
        vm.prank(owner);
        clean.refundAll();
        assertEq(alice.balance, 1 ether);
    }
}
