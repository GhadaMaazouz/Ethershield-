# EtherShield - Module 3
## Guide de reproduction des attaques (Version 1)

### 1. Objectif

Ce guide explique comment reproduire les six scénarios d'exploitation développés dans le Module 3 du projet EtherShield.

Les tests utilisent Foundry et Forge pour simuler les attaques sur une blockchain locale.

### 2. Prérequis

- Git
- Foundry (Forge)
- Solidity 0.8.24
- Dépendances du projet présentes dans le dossier lib/

### 3. Configuration du projet

Le fichier foundry.toml contient la configuration suivante :

- src = contracts
- test = tests
- solc_version = 0.8.24
- optimizer = true
- optimizer_runs = 200

### 4. Préparation

Ouvrir PowerShell dans le dossier racine du projet.

Vérifier Foundry :

    forge --version

Compiler les contrats :

    forge build

### 5. Reproduction des attaques

#### 5.1 Reentrancy Attack

Fichier de test :

    tests/Reentrancy.t.sol

Commande :

    forge test --match-path tests/Reentrancy.t.sol -vv

Fonction testée :

    testReentrancyAttack()

Résultat attendu : PASS.

Impact démontré : le contrat attaquant exploite la réentrance pour retirer les fonds du Vault.

#### 5.2 Access Control Attack

Fichier de test :

    tests/AccessControl.t.sol

Commande :

    forge test --match-path tests/AccessControl.t.sol -vv

Fonctions testées :

    testUnauthorizedOwnerChange()
    testUnauthorizedMint()

Résultat attendu : 2 tests PASS.

Impact démontré : un utilisateur non autorisé peut modifier le propriétaire du contrat et créer des tokens.

#### 5.3 Denial of Service (DoS)

Fichier de test :

    tests/DoS.t.sol

Commande :

    forge test --match-path tests/DoS.t.sol -vv

Fonction testée :

    testDenialOfServiceAttack()

Résultat attendu : PASS.

Impact démontré : un investisseur malveillant bloque le processus global de remboursement.

#### 5.4 Front-running Attack

Fichier de test :

    tests/FrontRunning.t.sol

Commande :

    forge test --match-path tests/FrontRunning.t.sol -vv

Fonction testée :

    testFrontRunningAttack()

Résultat attendu : PASS.

Impact démontré : l'attaquant profite de l'ordre des transactions pour prendre l'avantage dans une enchère.

Remarque : ce test simule un ordre de transactions défavorable. Il ne reproduit pas un véritable mempool Ethereum.

#### 5.5 Signature Replay Attack

Fichier de test :

    tests/SignatureReplay.t.sol

Commande :

    forge test --match-path tests/SignatureReplay.t.sol -vv

Fonction testée :

    testSignatureCanBeReplayed()

Résultat attendu : PASS.

Impact démontré : une même signature est réutilisée pour autoriser deux retraits de 2 ETH.

#### 5.6 tx.origin Attack

Fichier de test :

    tests/TxOrigin.t.sol

Commande :

    forge test --match-path tests/TxOrigin.t.sol -vv

Fonction testée :

    testTxOriginAttack()

Résultat attendu : PASS.

Impact démontré : un contrat malveillant exploite une vérification basée sur tx.origin pour détourner les fonds du portefeuille.

### 6. Exécution de tous les tests

Pour exécuter l'ensemble des tests du projet :

    forge test -vv

Résultat observé pendant la validation du projet :

- 11 suites de tests
- 30 tests réussis
- 0 échec
- 0 test ignoré

### 7. Preuves disponibles

Les résultats des tests sont sauvegardés dans le dossier evidence/.

Fichiers disponibles :

- tests-complets.txt
- Reentrancy.txt
- AccessControl.txt
- DoS.txt
- FrontRunning.txt
- SignatureReplay.txt
- TxOrigin.txt

### 8. Conclusion

Les six scénarios d'exploitation du Module 3 ont été reproduits avec succès à l'aide de Foundry.

Les sept tests associés aux attaques ont réussi.

La campagne globale de validation du projet a également réussi avec 30 tests sur 30.

Ce guide permet de reproduire les scénarios et de vérifier les résultats obtenus.

---
Projet : EtherShield
Module : 3 - Exploitation des vulnérabilités
Version du guide : 1.0
