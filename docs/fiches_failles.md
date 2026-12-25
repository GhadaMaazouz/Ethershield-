# EtherShield : fiches des failles

Ce document décrit les six contrats volontairement vulnérables du dossier `contracts/vulnerable/`. Pour chacun : la faille, sa cause, l'attaque possible, son impact et la correction prévue.

Tous les contrats sont écrits en Solidity ^0.8.24 et ne doivent être déployés que sur un réseau local (Anvil) avec des comptes et des fonds fictifs.

## Sommaire

1. [VulnerableVault : reentrancy](#1-vulnerablevault--reentrancy)
2. [AdminToken : contrôle d'accès](#2-admintoken--contrôle-daccès)
3. [TxOriginWallet : tx.origin](#3-txoriginwallet--txorigin)
4. [ReplayToken : rejeu de signature](#4-replaytoken--rejeu-de-signature)
5. [SimpleAuction : front-running](#5-simpleauction--front-running)
6. [RefundAll : déni de service](#6-refundall--déni-de-service)
7. [Déploiement](#déploiement)

## Vue d'ensemble

- **VulnerableVault** : reentrancy (SWC-107), sévérité critique
- **AdminToken** : contrôle d'accès manquant (SWC-105 / 106), sévérité critique
- **TxOriginWallet** : authentification par tx.origin (SWC-115), sévérité haute
- **ReplayToken** : rejeu de signature (SWC-121), sévérité haute
- **SimpleAuction** : front-running / MEV (SWC-114), sévérité moyenne
- **RefundAll** : déni de service (SWC-113), sévérité moyenne

---

## 1. VulnerableVault : reentrancy

- **Fichier :** `contracts/vulnerable/VulnerableVault.sol`
- **Fonction concernée :** `withdraw()`
- **Sévérité :** critique

**La faille.** Le vault envoie l'ETH à l'utilisateur avant de mettre son solde à zéro.

```solidity
(bool ok, ) = msg.sender.call{value: amount}("");
require(ok, "Envoi echoue");
balances[msg.sender] = 0;
```

**Cause.** L'état est modifié après l'appel externe. Le pattern Checks-Effects-Interactions n'est pas respecté : pendant l'appel, le solde de l'appelant est toujours intact.

**Attaque.** Un contrat attaquant dépose un peu d'ETH, puis appelle `withdraw()`. À la réception des fonds, sa fonction `receive()` rappelle `withdraw()`. Le solde n'ayant pas encore changé, le vault paie de nouveau, et ainsi de suite jusqu'à être vide.

**Impact.** Tous les dépôts peuvent être volés, y compris ceux des utilisateurs honnêtes.

**Preuve attendue.** Soldes du vault et de l'attaquant avant et après l'attaque, avec plusieurs dépôts honnêtes au départ.

**Correction prévue.** Mettre le solde à zéro avant l'envoi, et/ou utiliser `ReentrancyGuard` d'OpenZeppelin.

---

## 2. AdminToken : contrôle d'accès

- **Fichier :** `contracts/vulnerable/AdminToken.sol`
- **Fonctions concernées :** `setOwner()`, `mint()`
- **Sévérité :** critique

**La faille.** Deux fonctions réservées à l'administrateur sont ouvertes à tout le monde.

```solidity
function setOwner(address newOwner) external {
    owner = newOwner;
}

function mint(address to, uint256 amount) external {
    totalSupply += amount;
    balanceOf[to] += amount;
}
```

**Cause.** Aucune vérification de `msg.sender` sur des fonctions sensibles.

**Attaque.** N'importe quel compte appelle `setOwner` pour devenir owner, puis `mint` pour s'attribuer autant de tokens qu'il veut.

**Impact.** Prise de contrôle du contrat et création illimitée de tokens.

**Preuve attendue.** Depuis un compte non autorisé : `owner()` modifié, `totalSupply` et solde de l'attaquant en hausse.

**Correction prévue.** `AccessControl` d'OpenZeppelin, avec `MINTER_ROLE` exigé pour `mint` (`SecureAdminToken`). Slither ne signale pas cette faille.

---

## 3. TxOriginWallet : tx.origin

- **Fichier :** `contracts/vulnerable/TxOriginWallet.sol`
- **Fonction concernée :** `transferTo()`
- **Sévérité :** haute

**La faille.** L'autorisation repose sur `tx.origin`.

```solidity
require(tx.origin == owner, "Non autorise");
```

**Cause.** `tx.origin` est le compte qui a lancé la transaction au départ, pas celui qui appelle directement le contrat. Si l'owner appelle un contrat malveillant, `tx.origin` reste l'owner tout au long de la chaîne d'appels.

**Attaque.** L'attaquant déploie un contrat de phishing et pousse l'owner à l'appeler. Ce contrat appelle `transferTo` vers l'attaquant, et le test passe.

**Impact.** Les fonds du wallet sont volés sans que l'owner ait validé de transfert.

**Preuve attendue.** Solde du wallet avant et après l'appel de l'owner au contrat de phishing.

**Correction prévue.** Utiliser `msg.sender` (ou `Ownable`).

---

## 4. ReplayToken : rejeu de signature

- **Fichier :** `contracts/vulnerable/ReplayToken.sol`
- **Fonction concernée :** `withdrawWithSignature()`
- **Sévérité :** haute

**La faille.** L'owner signe un message `keccak256(to, amount)` pour autoriser un retrait. Le contrat vérifie la signature avec `ecrecover` et rien d'autre.

```solidity
bytes32 message = keccak256(abi.encodePacked(to, amount));
address signer = ecrecover(digest, v, r, s);
require(signer == owner, "Signature invalide");
```

**Cause.** La signature n'est liée à aucun contexte qui la rende utilisable une seule fois :

- pas de nonce : la même signature peut être envoyée plusieurs fois ;
- pas d'expiration : elle reste valable indéfiniment ;
- pas de séparation de domaine (chainId, adresse du contrat) : elle peut être rejouée sur un autre déploiement ou une autre chaîne.

**Attaque.** Une fois qu'une signature valide existe, on la soumet plusieurs fois jusqu'à vider le contrat.

**Impact.** Une seule autorisation permet plusieurs retraits.

**Preuve attendue.** Signer une fois avec `vm.sign` (Foundry), soumettre la même signature plusieurs fois, comparer les soldes.

**Correction prévue.** Nonce par signataire, deadline, et passage à EIP-712 (`EIP712` et `ECDSA` d'OpenZeppelin).

Cette faille est de nature logique : Slither ne devrait pas la signaler, ce qui est à noter dans les limites de l'audit.

---

## 5. SimpleAuction : front-running

- **Fichier :** `contracts/vulnerable/SimpleAuction.sol`
- **Fonction concernée :** `bid()`
- **Sévérité :** moyenne

**La faille.** Le résultat de l'enchère dépend de l'ordre dans lequel les transactions sont exécutées.

```solidity
require(block.timestamp < endTime, "Enchere terminee");
require(msg.value > highestBid, "Offre trop basse");
```

**Cause.** Les transactions en attente sont visibles dans le mempool, et leur ordre dépend du prix du gas ou du validateur.

**Attaque.** L'attaquant repère l'offre d'un utilisateur et la copie avec le même montant et un gas plus élevé, pour passer avant. Variante : enchérir à la toute dernière seconde.

**Impact.** Le gagnant n'est pas celui qui a enchéri le premier ni de bonne foi. Les autres participants perdent en équité.

**Preuve attendue.** Simuler deux offres de même montant dans deux ordres différents (A puis B, B puis A) et comparer `highestBidder`.

**Correction prévue.** Commit-reveal (envoi d'un hash de l'offre, puis révélation), ou prolongation de l'enchère quand une offre arrive juste avant la fin.

Comme pour le rejeu de signature, Slither ne devrait pas détecter cette faille.

---

## 6. RefundAll : déni de service

- **Fichier :** `contracts/vulnerable/RefundAll.sol`
- **Fonction concernée :** `refundAll()`
- **Sévérité :** moyenne

**La faille.** Tous les investisseurs sont remboursés dans une seule boucle, et un échec annule tout.

```solidity
for (uint256 i = 0; i < investors.length; i++) {
    ...
    (bool ok, ) = investor.call{value: amount}("");
    require(ok, "Remboursement echoue");
}
```

**Cause.** Un seul destinataire qui échoue bloque tous les autres. La boucle n'est pas bornée non plus : avec beaucoup d'investisseurs, elle peut dépasser la limite de gas.

**Attaque.** L'attaquant investit depuis un contrat dont la fonction `receive()` fait `revert`. Une fois dans la liste, il fait échouer tous les appels à `refundAll()`.

**Impact.** Les fonds de tous les investisseurs sont bloqués.

**Preuve attendue.** `refundAll()` fonctionne sans l'attaquant, puis échoue dès qu'il a investi.

**Correction prévue.** Pull payment : chaque investisseur retire lui-même ses fonds (`SecureRefund`).

---

## Déploiement

- **VulnerableVault :** pas d'argument, pas d'ETH à envoyer
- **AdminToken :** argument `initialSupply` (ex. 1000000), pas d'ETH
- **TxOriginWallet :** pas d'argument, constructeur payable (ex. 10 ETH fictifs)
- **ReplayToken :** pas d'argument, constructeur payable (ex. 10 ETH fictifs)
- **SimpleAuction :** argument `durationSeconds` (ex. 300), pas d'ETH
- **RefundAll :** pas d'argument, pas d'ETH

Avec Foundry : `forge build`, puis `anvil` dans un second terminal.
Déployer ensuite avec `scripts/DeployVulnerable.s.sol`.

## Scénarios avancés

- Combiner contrôle d'accès et reentrancy : un `setOwner` ouvert permet de modifier un paramètre critique, puis le vault est vidé.
- Multisig de laboratoire vulnérable (seuil modifiable sans vote, ou exécution rejouable).
