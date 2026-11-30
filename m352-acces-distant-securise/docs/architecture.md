# Architecture finale

## 1. Schéma

![Architecture de l'accès distant sécurisé](architecture.png)

Le schéma ci-dessus est l'architecture cible (poste distant + MFA, VPN, pare-feu, bastion, réseau interne, supervision). Le tableau de la section 3 donne sa correspondance avec les machines réellement déployées sur AWS.

## 2. Vue du déploiement AWS

```mermaid
flowchart LR
    PC["Poste distant<br/>WireGuard 10.8.0.X<br/>+ MFA (TOTP)"] -- "UDP 51820" --> IGW(("Internet<br/>Gateway"))
    IGW --> VM1
    subgraph VPC["VPC pfe-vpc 10.0.0.0/16"]
      subgraph SNVPN["sn-vpn"]
        VM1["VM1 vm1-vpn<br/>WireGuard + nftables + NAT<br/>10.0.1.78 / 51.21.124.22"]
      end
      subgraph SNDMZ["sn-dmz"]
        VM2["VM2 vm2-bastion<br/>SSH durci + MFA<br/>10.0.2.103"]
      end
      subgraph SNINT["sn-interne"]
        VM3["VM3 vm3-interne<br/>Nginx + UFW<br/>10.0.3.178"]
      end
      subgraph SNSUP["sn-supervision"]
        VM4["VM4 vm4-wazuh<br/>manager + indexer + dashboard<br/>10.0.4.107"]
      end
      VM1 -- "SSH 22 (nftables)" --> VM2
      VM2 -- "SSH 22 + HTTP 80" --> VM3
      VM1 -- "HTTPS 443 (dashboard)" --> VM4
      VM1 -. "agent Wazuh" .-> VM4
      VM2 -. "agent Wazuh" .-> VM4
      VM3 -. "agent Wazuh" .-> VM4
    end
```

## 3. Correspondance schéma ↔ déploiement

| Élément du schéma | Réalisation | Où |
|---|---|---|
| Poste distant + authentification forte | PC Windows/Linux avec WireGuard ; code TOTP (Google Authenticator) au bastion | PC des membres, VM2 |
| VPN (WireGuard) | Serveur WireGuard, réseau 10.8.0.0/24, port UDP 51820 | VM1 |
| Pare-feu | nftables : politique `drop` en entrée et en transit | VM1 |
| Bastion (DMZ) | SSH durci, clé + MFA, journalisation VERBOSE, fail2ban | VM2 (`sn-dmz`) |
| Réseau interne | Serveur web Nginx protégé par UFW et un Security Group | VM3 (`sn-interne`) |
| Journalisation et supervision | Wazuh : agents sur VM1, VM2, VM3 ; manager sur VM4 | VM4 (`sn-supervision`) |

## 4. Plan d'adressage

| Élément | Valeur |
|---|---|
| VPC `pfe-vpc` | 10.0.0.0/16 |
| `sn-vpn` | plage contenant 10.0.1.78 (masque à confirmer dans la console AWS) |
| `sn-dmz` | plage contenant 10.0.2.103 (masque à confirmer) |
| `sn-interne` | plage contenant 10.0.3.178 (masque à confirmer) |
| `sn-supervision` | plage contenant 10.0.4.107 (masque à confirmer) |
| Réseau du tunnel WireGuard | 10.8.0.0/24 (serveur 10.8.0.1, un membre par adresse 10.8.0.X) |
| Internet Gateway | `pfe-igw` |
| Tables de routage | `rt-public` (associée à `sn-vpn`, route 0.0.0.0/0 vers `pfe-igw`) ; `rt-prive` (trois autres sous-réseaux, route 0.0.0.0/0 vers l'interface réseau de VM1) |
| Elastic IP | 51.21.124.22 (VM1) |

## 5. Chemin complet d'une connexion d'administration

1. Le membre active le tunnel WireGuard sur son PC : un paquet UDP part vers 51.21.124.22:51820. C'est le seul port ouvert sur Internet.
2. VM1 authentifie le pair par sa clé publique et lui attribue son adresse (10.8.0.X). Le trafic du tunnel est chiffré.
3. Le pare-feu nftables de VM1 examine chaque flux. En transit, il n'autorise que : VPN → bastion en SSH, VPN → Wazuh en HTTPS. Tout le reste est rejeté.
4. Le membre se connecte au bastion (VM2) avec sa clé SSH, puis saisit le code TOTP à 6 chiffres.
5. Depuis le bastion, il rejoint VM3 (`ssh -J ubuntu@10.0.2.103 ubuntu@10.0.3.178`). UFW et le Security Group de VM3 n'acceptent que l'adresse du bastion.
6. Chaque étape est journalisée ; les agents Wazuh de VM1, VM2 et VM3 envoient les événements à VM4.

## 6. Flux autorisés et refusés

| Flux | Décision | Règle responsable |
|---|---|---|
| Internet → VM1 UDP 51820 | Autorisé | nftables `input` |
| Internet → VM1 TCP 22, 80, 443 | Refusé (filtré) | nftables `input` (politique drop) |
| VPN → VM1 SSH 22 | Autorisé | nftables `input` (interface wg0) |
| VPN → VM2 SSH 22 | Autorisé (puis MFA) | nftables `forward` |
| VPN → VM4 HTTPS 443 | Autorisé | nftables `forward` |
| VPN → VM3 (direct) | Refusé (timeout) | nftables `forward` (aucune règle) |
| VM2 → VM3 SSH 22 et HTTP 80 | Autorisé | UFW et Security Group de VM3 |
| VM1, VM2, VM3 → VM4 | Autorisé (agents) | Security Groups |

## 7. Zones à compléter avant le rendu

- Masques exacts des sous-réseaux et règles complètes des Security Groups de VM1, VM2 et VM4 (à relever dans la console AWS).
