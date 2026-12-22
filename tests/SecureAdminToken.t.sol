
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/fixed/SecureAdminToken.sol";

contract SecureAdminTokenTest is Test {
    SecureAdminToken token;

    address owner = address(0x1111);
    address alice = address(0x2222);
    address attacker = address(0x3333);

    function setUp() public {
        vm.prank(owner);
        token = new SecureAdminToken(1000);
    }

    function testOwnerCanMint() public {
        vm.prank(owner);
        token.mint(alice, 500);

        assertEq(token.balanceOf(alice), 500);
        assertEq(token.totalSupply(), 1500);
    }

    function testUnauthorizedMintBlocked() public {
        vm.prank(attacker);
        vm.expectRevert(bytes("Acces refuse"));
        token.mint(attacker, 500);

        assertEq(token.totalSupply(), 1000);
        assertEq(token.balanceOf(attacker), 0);
    }

    function testUnauthorizedOwnerChangeBlocked() public {
        vm.prank(attacker);
        vm.expectRevert(bytes("Acces refuse"));
        token.setOwner(attacker);

        assertEq(token.owner(), owner);
    }

    function testOwnerCanTransferOwnership() public {
        vm.prank(owner);
        token.setOwner(alice);

        assertEq(token.owner(), alice);
    }
}
