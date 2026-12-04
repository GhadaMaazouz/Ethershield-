// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract SecureReplayToken {
    address public owner;

    mapping(address => uint256) public nonces;

    uint256 private constant HALF_ORDER =
        0x7fffffffffffffffffffffffffffffff5d576e7357a4501ddfe92f46681b20a0;

    event Withdrawn(address indexed to, uint256 amount);

    constructor() payable {
        owner = msg.sender;
    }

    receive() external payable {}

    function getDigest(
        address payable to,
        uint256 amount,
        uint256 nonce
    ) public view returns (bytes32) {
        bytes32 message = keccak256(
            abi.encode(
                address(this),
                block.chainid,
                to,
                amount,
                nonce
            )
        );

        return keccak256(
            abi.encodePacked(
                "\x19Ethereum Signed Message:\n32",
                message
            )
        );
    }

    function withdrawWithSignature(
        address payable to,
        uint256 amount,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        require(to != address(0), "Adresse invalide");
        require(amount > 0, "Montant nul");
        require(address(this).balance >= amount, "Solde insuffisant");
        require(v == 27 || v == 28, "Signature invalide");
        require(uint256(s) <= HALF_ORDER, "Signature malleable");

        uint256 nonce = nonces[owner];

        bytes32 digest = getDigest(to, amount, nonce);

        address signer = ecrecover(digest, v, r, s);

        require(signer == owner && signer != address(0), "Signature invalide");

        nonces[owner] = nonce + 1;

       emit Withdrawn(to, amount);

(bool success, ) = to.call{value: amount}("");
require(success, "Envoi echoue");
    }

    function balance() external view returns (uint256) {
        return address(this).balance;
    }
}