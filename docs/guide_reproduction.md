# Guide de reproduction - Ethershield

## 1. Prerequis


- Remix IDE
- forge 
-anvil
slither 
- Git Bash


## 2. Installer les outils 


```bash
sudo dnf install -y git curl gcc gcc-c++ make python3 python3-pip


#foundry (forge,anvil,cast)
curl -L https://foundry.paradigm.xyz | bash
export PATH="$PATH:home/ghada/.foundry/bin"
source ~/.bashrc
foundryup


#slither 
pip3 install --user slither-analyzer solc-select
solc-select install 0.8.24
solc-selct use 0.8.24
export PATH="home/ghada/.local/bin:$PATH"
```

verifier:


```bash
forge --version
anvil --version
cast --version 
slither --version 
```
## 3. cloner le depot

```bash
cd ~
git clone https://github.com/GhadaMaazouz/Ethershield-.git
cd Ethershield-
git checkout vuln    #fix,main
```

## 4. Installer les dependences du projet 

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts
```

## 5. compiler et tester 

```bash 
forge build 
forge test -vvv
```

## 6. structure du projet 
contracts/
vulnerable/ contracts avec failles volontaires 
fixed/ contracts corriges
tests/
exploits/ tests qui prouvent les failles
fixed/ tests de non-regression
scripts/ scripts de deploiment
audit/ rapports Slither
docs/ documentation


## 7. Deployer sur un reseau local (Anvil)

terminal1:

```bash
anvil
```

terminal2: (avec une cle de test affichee par anvil)

```bash
forge script scripts/<NomDuscript>.s.sol \
--rpc-url http://127.0.0.1:8545 \
--private-key <cle de test anvil> \
--broadcast
```

## 8. lancer de travail en equipe 

```bash
slither . 
```

## 9. Regles de travail 

- toujours `git pull` 
- toujours `git add` / `commit` / `push` 
- ne jamais utiliser des vraie cle privee ni de reseau public
- une branche par type de travail `vuln` (contracts vulnerables + exploits), `fix` (correction), `main` (version stable)
