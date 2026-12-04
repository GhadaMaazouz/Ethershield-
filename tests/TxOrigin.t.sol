
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/vulnerable/TxOriginWallet.sol";
import "../contracts/attackers/TxOriginAttacker.sol";

contract TxOriginTest is Test {
    TxOriginWallet wallet;
    TxOriginAttacker maliciousContract;

    address owner = address(0x1111);
    address attacker = address(0x2222);

    function setUp() public {
        vm.deal(owner, 10 ether);

        vm.prank(owner);
        wallet = new TxOriginWallet{value: 10 ether}();

        vm.prank(attacker);
        maliciousContract =
            new TxOriginAttacker(payable(address(wallet)));
    }

    function testTxOriginAttack() public {
        uint256 initialBalance = address(wallet).balance;

        // Le propriétaire appelle le contrat malveillant.
        vm.prank(owner, owner);
        maliciousContract.attack();

        assertEq(address(wallet).balance, 0);
        assertEq(attacker.balance, initialBalance);
    }
}
