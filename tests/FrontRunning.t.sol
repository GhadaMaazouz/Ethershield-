// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/vulnerable/SimpleAuction.sol";

contract FrontRunningTest is Test {
    SimpleAuction auction;
    address alice = makeAddr("alice");
    address attacker = makeAddr("attacker");

    function setUp() public {
        auction = new SimpleAuction(1 hours);
        vm.deal(alice, 5 ether);
        vm.deal(attacker, 5 ether);
    }

    // Ordre normal : Alice est incluse en premier, elle gagne
    function testNormalOrderAliceWins() public {
        vm.prank(alice);
        auction.bid{value: 2 ether}();
        vm.prank(attacker);
        vm.expectRevert(bytes("Offre trop basse"));
        auction.bid{value: 2 ether}();
        assertEq(auction.highestBidder(), alice);
    }

    // Memes offres, ordre inverse : l'attaquant copie l'offre et passe devant
    function testFrontRunningAttack() public {
        vm.prank(attacker);
        auction.bid{value: 2 ether}();
        vm.prank(alice);
        vm.expectRevert(bytes("Offre trop basse"));
        auction.bid{value: 2 ether}();
        assertEq(auction.highestBidder(), attacker);
    }
}
