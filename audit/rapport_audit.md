# EtherShield : rapport d'audit

## 1. Périmètre et méthode

- **Contrats audités :** les six contrats de `contracts/vulnerable/` et leurs versions corrigées dans `contracts/fixed/`.
- **Environnement :** Solidity 0.8.24, Foundry, OpenZeppelin 5.7.0, réseau local uniquement, comptes et fonds fictifs.
- **Méthode :** revue manuelle, exploitation avec Forge, analyse statique avec Slither, correction, puis tests de non-régression, fuzzing et invariant.

## 2. Synthèse

| Faille | Contrat | Sévérité | Signalée par Slither | Correction | Statut |
| --- | --- | --- | --- | --- | --- |
| Reentrancy | VulnerableVault | Critique | Oui (`reentrancy-eth`) | SecureVault | Corrigée |
| Contrôle d'accès | AdminToken | Critique | Non | SecureAdminToken | Corrigée |
| tx.origin | TxOriginWallet | Haute | Oui (`tx-origin`) | SecureTxOriginWallet | Corrigée |
| Rejeu de signature | ReplayToken | Haute | Non | SecureReplayToken | Corrigée |
| Front-running | SimpleAuction | Moyenne | Non | SecureAuction | Corrigée, avec limites (section 5) |
| Déni de service | RefundAll | Moyenne | Oui (`calls-loop`) | SecureRefund | Corrigée |

**Slither n'a pas signalé la faille principale de trois contrats sur six.** La revue manuelle et les tests d'exploitation sont donc indispensables.

## 3. Failles

### 3.1 Reentrancy

- **Description :** `withdraw()` envoie l'ETH avant de remettre le solde à zéro.
- **Sévérité :** critique.
- **Impact :** un attaquant qui dépose 1 ETH repart avec 11 ETH et vide les 10 ETH d'un autre déposant.
- **Cause racine :** l'état est modifié après l'appel externe ; le modèle Checks-Effects-Interactions n'est pas respecté.
- **Preuve :** `testReentrancyAttack` (`tests/Reentrancy.t.sol`).
- **Correctif :** solde remis à zéro avant l'envoi et `ReentrancyGuard`.
- **Validation :** `test_ReentrancyAttackFails`, `test_FundsSafeAfterAttack` et `invariant_VaultBalanceEqualsLiabilities` passent.

### 3.2 Contrôle d'accès

- **Description :** `setOwner()` et `mint()` peuvent être appelées par n'importe quel compte.
- **Sévérité :** critique.
- **Impact :** prise de contrôle du contrat et création illimitée de tokens.
- **Cause racine :** aucune vérification de `msg.sender` sur des fonctions sensibles.
- **Preuve :** `testUnauthorizedOwnerChange` et `testUnauthorizedMint` (`tests/AccessControl.t.sol`).
- **Correctif :** `AccessControl` d'OpenZeppelin. `MINTER_ROLE` est exigé pour créer des tokens et `DEFAULT_ADMIN_ROLE` pour gérer les rôles. `setOwner()` est supprimée.
- **Validation :** `testUnauthorizedMintBlocked`, `testUnauthorizedCannotGrantRole` et `testFuzz_MintBlockedWithoutRole` passent.

### 3.3 tx.origin

- **Description :** `transferTo()` autorise l'appel si `tx.origin` est le propriétaire.
- **Sévérité :** haute.
- **Impact :** si le propriétaire appelle un contrat piégé, celui-ci vide le portefeuille.
- **Cause racine :** `tx.origin` désigne le compte à l'origine de la transaction, pas l'appelant direct.
- **Preuve :** `testTxOriginAttack` (`tests/TxOrigin.t.sol`).
- **Correctif :** vérification de `msg.sender`.
- **Validation :** `testTxOriginAttackBlocked` passe.

### 3.4 Rejeu de signature

- **Description :** la signature couvre seulement le destinataire et le montant.
- **Sévérité :** haute.
- **Impact :** une autorisation de 2 ETH est utilisée deux fois et retire 4 ETH ; elle peut être répétée jusqu'à vider le contrat.
- **Cause racine :** pas de nonce, pas d'expiration, pas de séparation de domaine.
- **Preuve :** `testSignatureCanBeReplayed` (`tests/SignatureReplay.t.sol`).
- **Correctif :** signature EIP-712 avec nonce et date limite ; le domaine inclut l'adresse du contrat et le chain ID.
- **Validation :** `testSignatureReplayBlocked`, `testExpiredSignatureBlocked`, `testOtherContractBlocked` et `testOtherChainBlocked` passent.

### 3.5 Front-running

- **Description :** les offres sont publiques et, à montant égal, la première incluse gagne.
- **Sévérité :** moyenne.
- **Impact :** un attaquant copie l'offre d'Alice, passe avant elle et remporte l'enchère.
- **Cause racine :** le résultat dépend de l'ordre des transactions et l'offre est visible avant son inclusion.
- **Preuve :** avec deux offres de 2 ETH, Alice gagne dans l'ordre normal (`testNormalOrderAliceWins`) et l'attaquant gagne dans l'ordre inverse (`testFrontRunningAttack`).
- **Correctif :** enchère commit-reveal ; l'engagement est lié à l'adresse de l'enchérisseur.
- **Validation :** `testAttackerCannotReuseAliceCommitment` et `testValidAuction` passent.

### 3.6 Déni de service

- **Description :** `refundAll()` rembourse tous les investisseurs dans une seule boucle.
- **Sévérité :** moyenne.
- **Impact :** un seul investisseur qui refuse l'ETH bloque les fonds de tous.
- **Cause racine :** un échec d'appel externe annule toute la transaction ; la boucle n'est pas bornée.
- **Preuve :** `refundAll()` réussit sans l'attaquant (`testRefundWorksWithoutAttacker`) et échoue avec lui (`testDenialOfServiceAttack`).
- **Correctif :** pull payment ; chaque investisseur retire sa propre part.
- **Validation :** `testAliceCanWithdrawDespiteMaliciousInvestor` et `testCannotWithdrawTwice` passent.

## 4. Résultats Slither

Slither 0.11.6 : 26 résultats sur les contrats vulnérables, 12 sur les contrats corrigés, dont aucun de niveau High ou Medium. Sorties brutes : `slither-vulnerable.txt` et `slither-fixed.txt`.

| Résultat | Contrat | Classement | Justification |
| --- | --- | --- | --- |
| `reentrancy-eth` | VulnerableVault | Confirmé | Exploité par `testReentrancyAttack` |
| `tx-origin`, `arbitrary-send-eth` | TxOriginWallet | Confirmé | Exploité par `testTxOriginAttack` |
| `calls-loop` | RefundAll | Confirmé | Exploité par `testDenialOfServiceAttack` |
| `reentrancy-eth` | RefundAll | Faux positif pour le vol de fonds | Fonction réservée au propriétaire, dépôt mis à zéro avant chaque envoi |
| `missing-zero-check` | AdminToken, ReplayToken, TxOriginWallet | Mineur | Les versions corrigées refusent l'adresse zéro |
| `reentrancy-events` | ReplayToken | Mineur | Seul l'ordre de l'événement est concerné |
| `timestamp` | SimpleAuction, SecureAuction, SecureReplayToken | Accepté | Une date limite exige `block.timestamp` |
| `low-level-calls` | Plusieurs | Informatif | Chaque valeur de retour est vérifiée |
| `immutable-states`, `constable-states`, `cache-array-length`, `unindexed-event-address` | Plusieurs | Optimisation ou style | Aucun effet sur la sécurité |

**Faux négatifs :** contrôle d'accès (AdminToken), rejeu de signature (ReplayToken) et front-running (SimpleAuction). Ce sont des erreurs de logique que l'analyse statique ne reconnaît pas.

## 5. Limites résiduelles

- **SecureAuction :** un enchérisseur peut ne pas révéler son offre et récupérer son dépôt sans pénalité.
- **SecureAuction :** le dépôt est public et révèle le montant maximal possible de l'offre. À offres égales, la première révélée gagne.
- **SecureAdminToken :** le déployeur reçoit les deux rôles ; le vol de sa clé donne le contrôle complet. Un multisig réduirait ce risque.
- **SecureReplayToken :** le propriétaire ne peut pas être changé si sa clé est compromise.
- **SecureRefund :** un contrat qui refuse l'ETH ne peut pas récupérer son propre dépôt, mais il ne bloque plus les autres.
- **Tests :** le front-running est simulé par l'ordre des appels, sans vrai mempool. L'invariant couvre SecureVault seulement.

## 6. Conclusion

Les six failles sont reproduites puis bloquées par les versions corrigées. La suite complète compte 45 tests réussis et aucun échec. Ces contrats restent un travail de laboratoire et ne doivent pas être déployés sur un réseau public.
