
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract SecureReplayToken is EIP712, ReentrancyGuard {

    address public immutable owner;

    mapping(address => uint256) public nonces;

    bytes32 private constant WITHDRAW_TYPEHASH =
        keccak256(
            "Withdraw(address to,uint256 amount,uint256 nonce,uint256 deadline)"
        );

    event Withdrawn(
        address indexed to,
        uint256 amount,
        uint256 nonce,
        uint256 deadline
    );

    constructor() payable EIP712("SecureReplayToken", "1") {
        owner = msg.sender;
    }

    receive() external payable {}

    function getDigest(
        address to,
        uint256 amount,
        uint256 nonce,
        uint256 deadline
    ) public view returns (bytes32) {

        bytes32 structHash = keccak256(
            abi.encode(
                WITHDRAW_TYPEHASH,
                to,
                amount,
                nonce,
                deadline
            )
        );

        return _hashTypedDataV4(structHash);
    }

    function withdrawWithSignature(
        address payable to,
        uint256 amount,
        uint256 deadline,
        bytes calldata signature
    ) external nonReentrant {

        require(to != address(0), "Adresse invalide");
        require(amount > 0, "Montant nul");
        require(block.timestamp <= deadline, "Signature expiree");
        require(address(this).balance >= amount, "Solde insuffisant");

        uint256 nonce = nonces[owner];

        bytes32 digest = getDigest(
            to,
            amount,
            nonce,
            deadline
        );

        address signer = ECDSA.recover(digest, signature);

        require(signer == owner, "Signature invalide");

        // Consommer le nonce avant l'interaction externe
        nonces[owner] = nonce + 1;

        emit Withdrawn(to, amount, nonce, deadline);

        (bool success, ) = to.call{value: amount}("");
        require(success, "Envoi echoue");
    }

    function balance() external view returns (uint256) {
        return address(this).balance;
    }
}
