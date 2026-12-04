// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title SimpleAuction - CONTRAT VOLONTAIREMENT VULNERABLE (labo uniquement)
/// @notice Faille : Front-running / MEV (SWC-114, transaction-ordering dependence)
contract SimpleAuction {
    address public seller;
    address public highestBidder;
    uint256 public highestBid;
    uint256 public endTime;
    bool public ended;
    mapping(address => uint256) public pendingReturns;

    event NewBid(address indexed bidder, uint256 amount);
    event AuctionEnded(address winner, uint256 amount);

    constructor(uint256 durationSeconds) {
        seller = msg.sender;
        endTime = block.timestamp + durationSeconds;
    }

    // FAILLE: les encheres sont en clair et le gagnant depend uniquement de
    // l'ordre d'inclusion. Un attaquant qui voit une enchere dans le mempool
    // envoie la sienne avec un gas price plus eleve (front-run) pour passer
    // devant, ou la place juste avant la cloture (sniping).
    function bid() external payable {
        require(block.timestamp < endTime, "Enchere terminee");
        require(msg.value > highestBid, "Offre trop basse");

        if (highestBidder != address(0)) {
            pendingReturns[highestBidder] += highestBid;
        }
        highestBidder = msg.sender;
        highestBid = msg.value;
        emit NewBid(msg.sender, msg.value);
    }

    function withdrawRefund() external {
        uint256 amount = pendingReturns[msg.sender];
        require(amount > 0, "Rien a rembourser");
        pendingReturns[msg.sender] = 0;
        (bool ok, ) = msg.sender.call{value: amount}("");
        require(ok, "Envoi echoue");
    }

    function endAuction() external {
        require(block.timestamp >= endTime, "Pas encore terminee");
        require(!ended, "Deja terminee");
        ended = true;
        emit AuctionEnded(highestBidder, highestBid);
        (bool ok, ) = seller.call{value: highestBid}("");
        require(ok, "Envoi echoue");
    }
}

