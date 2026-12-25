# Guide de reproduction - EtherShield

## 1. Prérequis

- Git
- Git Bash ou terminal Linux
- Python 3
- Foundry (Forge, Anvil et Cast)
- Slither
- solc-select
- Solidity 0.8.24

## 2. Installer les outils

### Sous Linux Fedora

```bash
sudo dnf install -y git curl gcc gcc-c++ make python3 python3-pip

# Installer Foundry
curl -L https://foundry.paradigm.xyz | bash
source ~/.bashrc
foundryup

# Installer Slither et solc-select
python3 -m pip install --user slither-analyzer solc-select

# Installer et sélectionner Solidity 0.8.24
solc-select install 0.8.24
solc-select use 0.8.24

# Ajouter les exécutables au PATH
export PATH="$HOME/.foundry/bin:$HOME/.local/bin:$PATH"
```

### Vérifier les installations

```bash
forge --version
anvil --version
cast --version
slither --version
solc-select versions
```

## 3. Cloner le dépôt

```bash
cd ~
git clone https://github.com/GhadaMaazouz/Ethershield-.git
cd Ethershield-

# Récupérer la branche d'intégration
git checkout integration
git pull origin integration
```

## 4. Installer les dépendances du projet

```bash
git submodule update --init --depth 1 --progress
```

Vérifier les dépendances :

```bash
ls lib/
```

## 5. Compiler et tester

### Compilation

```bash
forge build
```

### Exécuter tous les tests

```bash
forge test -vvv
```

### Exécuter les tests par vulnérabilité

```bash
# Reentrancy
forge test --match-contract ReentrancyTest -vvv

# Access Control
forge test --match-contract AccessControlTest -vvv
forge test --match-contract SecureAdminTokenTest -vvv

# Denial of Service
forge test --match-contract DoSTest -vvv
forge test --match-contract SecureRefundTest -vvv

# Front-Running
forge test --match-contract FrontRunningTest -vvv
forge test --match-contract SecureAuctionTest -vvv

# Signature Replay
forge test --match-contract SignatureReplayTest -vvv
forge test --match-contract SecureReplayTokenTest -vvv

# TxOrigin
forge test --match-contract TxOriginTest -vvv
forge test --match-contract SecureTxOriginTest -vvv

# Secure Vault
forge test --match-contract SecureVaultTest -vvv
```




## 6. Structure du projet

```text
Ethershield/
│
├── contracts/
│   ├── vulnerable/       # Contrats volontairement vulnérables
│   ├── fixed/            # Contrats corrigés
│   └── attackers/        # Contrats utilisés pour les attaques
│
├── tests/                # Tests d'exploitation et de non-régression
│
├── scripts/              # Scripts de déploiement
│
├── audit/                # Rapports d'analyse Slither
│
├── evidence/             # Preuves et résultats des tests
│
├── docs/                 # Documentation et fiches de vulnérabilités
│
├── foundry.toml          # Configuration Foundry
└── README.md
```

## 7. Reproduire les attaques sur Anvil

### Terminal 1 : démarrer le réseau local

```bash
anvil
```

Anvil démarre une blockchain locale et affiche des comptes de test ainsi que leurs clés privées.

### Terminal 2 : vérifier le réseau

```bash
cast chain-id --rpc-url http://127.0.0.1:8545
```

Déployer les six contrats vulnérables :

```bash
forge script scripts/DeployVulnerable.s.sol --rpc-url http://127.0.0.1:8545 --private-key <cle_de_test_anvil> --broadcast
```

Les comptes de test et leurs clés privées sont affichés directement dans le terminal où Anvil est démarré.

## 8. Audit statique avec Slither

Depuis la racine du projet :

```bash
slither .
```

Pour enregistrer le résultat :

```bash
slither . --filter-paths "lib/|attackers/|contracts/fixed/" > audit/slither-vulnerable.txt 2>&1
slither . --filter-paths "lib/|attackers/|contracts/vulnerable/" > audit/slither-fixed.txt 2>&1
```

Consulter le rapport :

```bash
cat audit/slither-vulnerable.txt audit/slither-fixed.txt
```

Les alertes doivent être analysées et classées selon leur gravité et leur pertinence. Les contrats vulnérables sont volontairement conservés pour les démonstrations.

## 9. Vérification finale

```bash
forge clean
forge build
forge test -vvv
slither .
git status -sb
```

Vérifier que :
- La compilation réussit.
- Les tests passent.
- Les rapports d'audit sont disponibles.
- Les preuves d'exploitation sont conservées dans `evidence/`.
- La documentation correspond à la version actuelle du dépôt.

## 10. Règles de travail en équipe

- Toujours récupérer les dernières modifications avec `git pull`.
- Créer une branche adaptée à sa tâche.
- Tester les modifications avant de les envoyer.
- Utiliser `git add`, `git commit` et `git push`.
- Ne jamais utiliser de véritables clés privées.
- Ne jamais exécuter les attaques sur un réseau Ethereum public.
- Effectuer toutes les démonstrations sur Anvil.

## 11. Avertissement de sécurité

Ce projet est réalisé dans un cadre académique et pédagogique.

Les contrats vulnérables sont destinés uniquement à démontrer les failles de sécurité des smart contracts. Toutes les expérimentations doivent être effectuées sur un environnement local isolé avec des comptes fictifs.