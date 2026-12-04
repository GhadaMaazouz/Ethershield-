// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/fixed/SecureAuction.sol";

contract SecureAuctionTest is Test {
    SecureAuction auction;

    address seller = address(1);
    address alice = address(2);
    address bob = address(3);

    uint256 aliceSecret = 12345;
    uint256 bobSecret = 67890;

    function setUp() public {
        vm.warp(1000);

        vm.deal(seller, 10 ether);
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);

        vm.prank(seller);
        auction = new SecureAuction(100, 100);
    }

    function makeCommitment(
        address bidder,
        uint256 amount,
        uint256 secret
    ) internal view returns (bytes32) {
        return keccak256(
            abi.encode(
                bidder,
                amount,
                bytes32(secret),
                address(auction),
                block.chainid
            )
        );
    }

    function testValidAuction() public {
        vm.prank(alice);
        auction.commitBid{value: 3 ether}(
            makeCommitment(alice, 2 ether, aliceSecret)
        );

        vm.prank(bob);
        auction.commitBid{value: 4 ether}(
            makeCommitment(bob, 3 ether, bobSecret)
        );

        vm.warp(1100);

        vm.prank(alice);
        auction.revealBid(2 ether, bytes32(aliceSecret));

        vm.prank(bob);
        auction.revealBid(3 ether, bytes32(bobSecret));

        assertEq(auction.highestBidder(), bob);
        assertEq(auction.highestBid(), 3 ether);

        vm.warp(1200);
        auction.endAuction();

        vm.prank(alice);
        auction.claimRefund();

        vm.prank(bob);
        auction.claimRefund();

        vm.prank(seller);
        auction.claimRefund();

        assertEq(alice.balance, 10 ether);
        assertEq(bob.balance, 7 ether);
        assertEq(seller.balance, 13 ether);
    }

    function testInvalidRevealBlocked() public {
        vm.prank(alice);
        auction.commitBid{value: 3 ether}(
            makeCommitment(alice, 2 ether, aliceSecret)
        );

        vm.warp(1100);

        vm.prank(alice);
        vm.expectRevert(bytes("Offre invalide"));
        auction.revealBid(2 ether, bytes32(bobSecret));
    }

    function testRevealBeforeCommitEndBlocked() public {
        vm.prank(alice);
        auction.commitBid{value: 3 ether}(
            makeCommitment(alice, 2 ether, aliceSecret)
        );

        vm.prank(alice);
        vm.expectRevert(bytes("Hors phase reveal"));
        auction.revealBid(2 ether, bytes32(aliceSecret));
    }

    function testCommitAfterCommitPhaseBlocked() public {
        vm.warp(1100);

        vm.prank(alice);
        vm.expectRevert(bytes("Phase commit terminee"));
        auction.commitBid{value: 3 ether}(bytes32(uint256(1)));
    }

    function testUnrevealedDepositRefundable() public {
        vm.prank(alice);
        auction.commitBid{value: 2 ether}(
            makeCommitment(alice, 1 ether, aliceSecret)
        );

        vm.warp(1200);
        auction.endAuction();

        vm.prank(alice);
        auction.claimRefund();

        assertEq(alice.balance, 10 ether);
    }

    function testRevealAfterRevealPhaseBlocked() public {
        vm.prank(alice);
        auction.commitBid{value: 3 ether}(
            makeCommitment(alice, 2 ether, aliceSecret)
        );

        vm.warp(1200);

        vm.prank(alice);
        vm.expectRevert(bytes("Hors phase reveal"));
        auction.revealBid(2 ether, bytes32(aliceSecret));
    }
}