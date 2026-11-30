# Procédure de lancement et de reproduction

> **Avertissement honnête.** Les scripts de `scripts/` reprennent les commandes et configurations réellement exécutées pendant le projet (guide de réalisation et rapports des membres), en les rendant répétables : vérifications de syntaxe avant application, garde-fous anti-verrouillage, un client VPN par membre. Ils n'ont pas été rejoués de bout en bout sur une infrastructure vierge. Lors d'une reproduction, exécuter les étapes une par une et vérifier chaque résultat.

## 0. Prérequis

- Un compte AWS (Free Tier suffisant avec `m7i-flex.large` pour Wazuh), région `eu-north-1`.
- Une paire de clés SSH par membre (`cle_prenom` / `cle_prenom.pub`), clés publiques déposées sur les VM.
- Sur le PC : WireGuard, un client SSH (OpenSSH), un lecteur TOTP (Google Authenticator).
- Budget : éteindre (Stop) les VM hors des séances de travail ; ne jamais faire Terminate avant la fin du projet.

## 1. Réseau AWS (console)

1. Créer le VPC `pfe-vpc` : 10.0.0.0/16.
2. Créer 4 sous-réseaux : `sn-vpn`, `sn-dmz`, `sn-interne`, `sn-supervision` (adresses 10.0.1.x, 10.0.2.x, 10.0.3.x, 10.0.4.x).
3. Créer l'Internet Gateway `pfe-igw` et l'attacher au VPC.
4. Table `rt-public` (associée à `sn-vpn`) : route 0.0.0.0/0 vers `pfe-igw`. Table `rt-prive` (associée aux trois autres sous-réseaux).
5. Lancer 4 instances Ubuntu 24.04 : `vm1-vpn`, `vm2-bastion`, `vm3-interne` en `t3.micro` ; `vm4-wazuh` en `m7i-flex.large` (8 Go de RAM).
6. Associer une Elastic IP à VM1 (51.21.124.22 dans notre déploiement ; à remplacer par la vôtre dans les scripts et configurations).
7. Sur VM1, désactiver le contrôle source/destination de l'instance, puis ajouter à `rt-prive` la route 0.0.0.0/0 vers l'interface réseau de VM1 (NAT pour les VM privées).
8. Security Groups : VM1 doit accepter l'UDP 51820 depuis Internet ; VM2, VM3 et VM4 n'acceptent que les flux venant des adresses privées nécessaires (bastion vers VM3 en HTTP 80, agents vers VM4 en 1514/1515, accès au dashboard en 443 depuis VM1). Relever et archiver les règles exactes pour le rapport.

## 2. VM1 : VPN, pare-feu, NAT

```bash
git clone <URL_DU_DEPOT> && cd m352-acces-distant-securise
sudo bash scripts/01-vm1-wireguard-nftables.sh
sudo bash scripts/06-add-vpn-client.sh prenom 5      # un membre = un numéro différent (10.8.0.5)
```

Transmettre `client-prenom.conf` au membre de façon sûre, puis le supprimer du serveur. Le membre l'importe dans WireGuard (« Importer un tunnel ») et active le tunnel.

Vérification : `ping 10.8.0.1` depuis le PC ; `sudo wg show` sur VM1 (handshake récent).

## 3. Se connecter aux VM privées

Tunnel actif, puis :

```bash
ssh -i ~/.ssh/cle_prenom ubuntu@10.0.1.78                           # VM1
ssh -J ubuntu@10.0.1.78 ubuntu@10.0.2.103                           # VM2 (bastion)
ssh -J ubuntu@10.0.2.103 ubuntu@10.0.3.178                          # VM3 via le bastion
```

## 4. VM2 : bastion + MFA

```bash
google-authenticator -t -d -f -r 3 -R 30 -W     # en tant qu'utilisateur : scanner le QR code, noter les codes de secours (hors Git)
sudo bash scripts/02-vm2-bastion.sh
```

Test : garder la session ouverte, ouvrir un autre terminal et se connecter ; le code à 6 chiffres doit être demandé.

## 5. VM3 : serveur interne

```bash
sudo BASTION_IP=10.0.2.103 bash scripts/03-vm3-nginx-ufw.sh      # à lancer depuis le bastion (ssh -J)
```

Dans AWS : Security Group de VM3, HTTP 80 depuis `10.0.2.103/32` uniquement.

## 6. VM4 : Wazuh puis agents

```bash
sudo bash scripts/04-vm4-wazuh-install.sh            # 15 à 20 min ; noter le mot de passe admin (hors Git)
# Sur VM1, VM2 et VM3 :
sudo bash scripts/05-install-wazuh-agent.sh vm1-vpn      # puis vm2-bastion, vm3-interne
# Sur VM4 :
sudo /var/ossec/bin/agent_control -l                 # les 3 agents doivent être « Active »
```

Tableau de bord : `https://10.0.4.107` à travers le VPN (certificat auto-signé).

## 7. Tests

| Où | Commande |
|---|---|
| PC, VPN coupé | `.\scripts\tests\tests-client.ps1 -Phase sans-vpn` |
| PC, VPN actif | `.\scripts\tests\tests-client.ps1 -Phase avec-vpn -Key "$env:USERPROFILE\.ssh\cle_prenom"` |
| VM1, VM2, VM3, VM4 | `sudo bash scripts/tests/tests-serveurs.sh vm1` (puis `vm2`, `vm3`, `vm4`) |
| Depuis VM1 | `bash scripts/tests/test-detection-wazuh.sh` puis consulter Wazuh (Threat Hunting) |
| PC, Wireshark | filtre `udp.port == 51820` pendant un ping vers 10.8.0.1 |

Résultats attendus : voir [tests-et-preuves.md](tests-et-preuves.md).

## 8. Fin de projet

- Changer les secrets utilisés pendant les tests : clés WireGuard, secrets et codes de secours MFA, mot de passe Wazuh.
- Arrêter les VM (Stop) pour maîtriser le budget ; garder l'Elastic IP jusqu'à la fin de la notation.
