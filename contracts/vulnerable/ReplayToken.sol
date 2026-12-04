// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title ReplayToken - CONTRAT VOLONTAIREMENT VULNERABLE (labo uniquement)
/// @notice Faille : Signature Replay (SWC-121)
/// @dev Le contrat detient de l'ETH. L'owner autorise un retrait en signant
///      hash(to, amount). La signature est valable indefiniment et rejouable.
contract ReplayToken {
    address public owner;

    event Withdrawn(address indexed to, uint256 amount);

    constructor() payable {
        owner = msg.sender;
    }

    receive() external payable {}

    function withdrawWithSignature(
        address payable to,
        uint256 amount,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        // FAILLE 1: pas de nonce -> la meme signature peut etre rejouee
        // FAILLE 2: pas d'expiration (deadline)
        // FAILLE 3: pas de separation de domaine (chainId, adresse du contrat)
        bytes32 message = keccak256(abi.encodePacked(to, amount));
        bytes32 digest = keccak256(
            abi.encodePacked("\x19Ethereum Signed Message:\n32", message)
        );

        address signer = ecrecover(digest, v, r, s);
        require(signer != address(0) && signer == owner, "Signature invalide");

        (bool ok, ) = to.call{value: amount}("");
        require(ok, "Envoi echoue");
        emit Withdrawn(to, amount);
    }

    function balance() external view returns (uint256) {
        return address(this).balance;
    }
}

