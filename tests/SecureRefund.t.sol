// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/fixed/SecureRefund.sol";
import "../contracts/attackers/RefundAttacker.sol";

contract SecureRefundTest is Test {
    SecureRefund refund;
    RefundAttacker maliciousInvestor;

    address alice = address(0x2222);
    address attacker = address(0x3333);

    function setUp() public {
        refund = new SecureRefund();

        vm.deal(alice, 2 ether);
        vm.deal(attacker, 2 ether);

        // Alice investit 1 ETH.
        vm.prank(alice);
        refund.invest{value: 1 ether}();

        // L'investisseur malveillant investit 1 ETH.
        vm.prank(attacker);
        maliciousInvestor = new RefundAttacker();

        vm.prank(attacker);
        maliciousInvestor.invest{value: 1 ether}(address(refund));
    }

    function testAliceCanWithdrawDespiteMaliciousInvestor() public {
        assertEq(refund.deposits(alice), 1 ether);
        assertEq(refund.deposits(address(maliciousInvestor)), 1 ether);

        // Le retrait de l'attaquant échoue.
        vm.expectRevert(bytes("Remboursement echoue"));
        maliciousInvestor.claim(address(refund));

        // L'échec de l'attaquant ne bloque pas Alice.
        vm.prank(alice);
        refund.claimRefund();

        assertEq(alice.balance, 2 ether);
        assertEq(refund.deposits(alice), 0);
        assertEq(refund.deposits(address(maliciousInvestor)), 1 ether);
        assertEq(address(refund).balance, 1 ether);
    }

    function testCannotWithdrawTwice() public {
        vm.prank(alice);
        refund.claimRefund();

        vm.expectRevert(bytes("Aucun remboursement disponible"));
        vm.prank(alice);
        refund.claimRefund();
    }

    function testInvestorCanWithdrawFullDeposit() public {
        vm.prank(alice);
        refund.claimRefund();

        assertEq(alice.balance, 2 ether);
        assertEq(refund.deposits(alice), 0);
    }
}
