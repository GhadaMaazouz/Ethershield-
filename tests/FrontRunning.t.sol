
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/vulnerable/SimpleAuction.sol";

contract FrontRunningTest is Test {
    SimpleAuction auction;

    address seller = address(0x1111);
    address alice = address(0x2222);
    address attacker = address(0x3333);

    function setUp() public {
        vm.deal(alice, 5 ether);
        vm.deal(attacker, 5 ether);

        vm.prank(seller);
        auction = new SimpleAuction(1 hours);
    }

    function testFrontRunningAttack() public {
        // L'attaquant passe avant Alice avec une enchère supérieure
        vm.prank(attacker);
        auction.bid{value: 2.5 ether}();

        // Alice tente ensuite son enchère de 2 ETH
        vm.startPrank(alice);
        vm.expectRevert(bytes("Offre trop basse"));
        auction.bid{value: 2 ether}();
        vm.stopPrank();

        // Vérification du résultat
        assertEq(auction.highestBidder(), attacker);
        assertEq(auction.highestBid(), 2.5 ether);
    }
}
