// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../contracts/vulnerable/VulnerableVault.sol";
import "../contracts/vulnerable/AdminToken.sol";
import "../contracts/vulnerable/TxOriginWallet.sol";
import "../contracts/vulnerable/ReplayToken.sol";
import "../contracts/vulnerable/SimpleAuction.sol";
import "../contracts/vulnerable/RefundAll.sol";

contract DeployVulnerable is Script {
    function run() external {
        require(block.chainid == 31337, "Anvil uniquement");
        vm.startBroadcast();
        console.log("VulnerableVault", address(new VulnerableVault()));
        console.log("AdminToken     ", address(new AdminToken(1_000_000)));
        console.log("TxOriginWallet ", address(new TxOriginWallet{value: 10 ether}()));
        console.log("ReplayToken    ", address(new ReplayToken{value: 10 ether}()));
        console.log("SimpleAuction  ", address(new SimpleAuction(300)));
        console.log("RefundAll      ", address(new RefundAll()));
        vm.stopBroadcast();
    }
}
