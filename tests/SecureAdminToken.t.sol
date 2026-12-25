// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "@openzeppelin/contracts/access/IAccessControl.sol";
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

    function testInitialRolesAssigned() public view {
        assertTrue(token.hasRole(token.DEFAULT_ADMIN_ROLE(), owner));
        assertTrue(token.hasRole(token.MINTER_ROLE(), owner));
    }

    function testOwnerCanMint() public {
        vm.prank(owner);
        token.mint(alice, 500);

        assertEq(token.balanceOf(alice), 500);
        assertEq(token.totalSupply(), 1500);
    }

    function testUnauthorizedMintBlocked() public {
        bytes32 minterRole = token.MINTER_ROLE();

        vm.expectRevert(
            abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, attacker, minterRole)
        );

        vm.prank(attacker);
        token.mint(attacker, 500);

        assertEq(token.totalSupply(), 1000);
        assertEq(token.balanceOf(attacker), 0);
    }

    function testAdminCanGrantMinterRole() public {
        bytes32 minterRole = token.MINTER_ROLE();

        vm.prank(owner);
        token.grantRole(minterRole, alice);

        assertTrue(token.hasRole(minterRole, alice));

        vm.prank(alice);
        token.mint(alice, 200);

        assertEq(token.balanceOf(alice), 200);
    }

    function testAdminCanRevokeMinterRole() public {
        bytes32 minterRole = token.MINTER_ROLE();

        vm.prank(owner);
        token.grantRole(minterRole, alice);

        vm.prank(owner);
        token.revokeRole(minterRole, alice);

        assertFalse(token.hasRole(minterRole, alice));

        vm.expectRevert(
            abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, alice, minterRole)
        );

        vm.prank(alice);
        token.mint(alice, 100);
    }

    function testUnauthorizedCannotGrantRole() public {
        bytes32 minterRole = token.MINTER_ROLE();
        bytes32 adminRole = token.DEFAULT_ADMIN_ROLE();

        vm.expectRevert(
            abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, attacker, adminRole)
        );

        vm.prank(attacker);
        token.grantRole(minterRole, attacker);
    }

    function testUnauthorizedCannotRevokeRole() public {
        bytes32 minterRole = token.MINTER_ROLE();
        bytes32 adminRole = token.DEFAULT_ADMIN_ROLE();

        vm.expectRevert(
            abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, attacker, adminRole)
        );

        vm.prank(attacker);
        token.revokeRole(minterRole, owner);
    }

    function testTransferStillWorks() public {
        vm.prank(owner);
        bool success = token.transfer(alice, 200);

        assertTrue(success);
        assertEq(token.balanceOf(alice), 200);
        assertEq(token.balanceOf(owner), 800);
    }

    // Fuzzing : aucune adresse sans MINTER_ROLE ne peut creer de tokens
    function testFuzz_MintBlockedWithoutRole(address caller, uint256 amount) public {
        vm.assume(caller != owner);
        bytes32 minterRole = token.MINTER_ROLE();

        vm.expectRevert(
            abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, caller, minterRole)
        );
        vm.prank(caller);
        token.mint(caller, amount);
    }
}
