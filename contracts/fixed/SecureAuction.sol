// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title SecureAuction
/// @notice Enchere securisee avec Commit-Reveal
contract SecureAuction {
    address public immutable seller;
    address public highestBidder;

    uint256 public highestBid;
    uint256 public immutable commitEnd;
    uint256 public immutable revealEnd;

    bool public ended;

    mapping(address => bytes32) public commitments;
    mapping(address => uint256) public deposits;
    mapping(address => bool) public revealed;
    mapping(address => uint256) public credits;

    event BidCommitted(address indexed bidder);
    event BidRevealed(address indexed bidder, uint256 amount);
    event AuctionEnded(address indexed winner, uint256 amount);
    event RefundClaimed(address indexed user, uint256 amount);

    constructor(uint256 commitDuration, uint256 revealDuration) {
        require(commitDuration > 0, "Duree commit invalide");
        require(revealDuration > 0, "Duree reveal invalide");

        seller = msg.sender;
        commitEnd = block.timestamp + commitDuration;
        revealEnd = commitEnd + revealDuration;
    }

    function commitBid(bytes32 commitment) external payable {
        require(block.timestamp < commitEnd, "Phase commit terminee");
        require(commitment != bytes32(0), "Commitment invalide");
        require(commitments[msg.sender] == bytes32(0), "Deja engage");
        require(msg.value > 0, "Depot nul");

        commitments[msg.sender] = commitment;
        deposits[msg.sender] = msg.value;

        emit BidCommitted(msg.sender);
    }

    function revealBid(uint256 amount, bytes32 secret) external {
        require(
            block.timestamp >= commitEnd &&
            block.timestamp < revealEnd,
            "Hors phase reveal"
        );

        require(commitments[msg.sender] != bytes32(0), "Aucun engagement");
        require(!revealed[msg.sender], "Deja revele");

        bytes32 expected = keccak256(
            abi.encode(
                msg.sender,
                amount,
                secret,
                address(this),
                block.chainid
            )
        );

        require(expected == commitments[msg.sender], "Offre invalide");
        require(amount > 0, "Offre nulle");
        require(amount <= deposits[msg.sender], "Depot insuffisant");

        revealed[msg.sender] = true;

        if (amount > highestBid) {
            // L'ancien gagnant devient remboursable
            if (highestBidder != address(0)) {
                credits[highestBidder] += deposits[highestBidder];
                deposits[highestBidder] = 0;
            }

            highestBidder = msg.sender;
            highestBid = amount;
        } else {
            // Le participant perdant récupère son dépôt
            credits[msg.sender] += deposits[msg.sender];
            deposits[msg.sender] = 0;
        }

        emit BidRevealed(msg.sender, amount);
    }

    function endAuction() external {
        require(block.timestamp >= revealEnd, "Reveal non termine");
        require(!ended, "Deja terminee");

        ended = true;

        if (highestBidder != address(0)) {
            // Remboursement de l'excedent du gagnant
            credits[highestBidder] +=
                deposits[highestBidder] - highestBid;

            deposits[highestBidder] = 0;

            // Paiement du vendeur
            credits[seller] += highestBid;
        }

        emit AuctionEnded(highestBidder, highestBid);
    }

    function claimRefund() external {
        require(ended, "Enchere non terminee");

        uint256 amount = credits[msg.sender] + deposits[msg.sender];

        require(amount > 0, "Rien a retirer");

        // Effects : mise a jour avant l'appel externe
        credits[msg.sender] = 0;
        deposits[msg.sender] = 0;

        emit RefundClaimed(msg.sender, amount);

        // Interaction : transfert des ETH
        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Remboursement echoue");
    }
}
