# Accès distant sécurisé pour une équipe technique

Projet de classe · Déploiement sur **AWS** (région `eu-north-1`)

Ce dépôt contient le dossier technique du projet : architecture finale, scripts et fichiers de configuration, preuves (captures) et procédure de reproduction.

## Objectif

Permettre à une équipe technique d'administrer des serveurs **sans exposer les services internes à Internet**. Une seule porte d'entrée publique existe (le port UDP 51820 du VPN). Tout accès doit suivre le chemin imposé :

```
Poste distant ──► VPN WireGuard ──► Pare-feu nftables ──► Bastion SSH + MFA ──► Serveur interne
   (VM1)             (VM1)               (VM2)                  (VM3)
                                  Journalisation et supervision : Wazuh (VM4)
```

## Architecture finale en bref

| VM | Rôle | Zone / sous-réseau | IP privée | IP publique |
|---|---|---|---|---|
| VM1 `vm1-vpn` | Serveur WireGuard, pare-feu nftables, NAT | `sn-vpn` | 10.0.1.78 | 51.21.124.22 (Elastic IP) |
| VM2 `vm2-bastion` | Bastion SSH durci + MFA (TOTP) | `sn-dmz` | 10.0.2.103 | aucune |
| VM3 `vm3-interne` | Serveur interne Nginx (UFW) | `sn-interne` | 10.0.3.178 | aucune |
| VM4 `vm4-wazuh` | Wazuh (manager, indexer, dashboard) | `sn-supervision` | 10.0.4.107 | aucune |

Réseau : VPC `pfe-vpc` (10.0.0.0/16), Internet Gateway `pfe-igw`, tables de routage `rt-public` et `rt-prive`. Détail et schéma : [docs/architecture.md](docs/architecture.md).

> Remarque : le préfixe « pfe » de certains noms de ressources (`pfe-vpc`, `pfe-igw`, page « Serveur interne PFE ») est un simple nom technique. Il s'agit bien d'un projet de classe.

## Contenu du dépôt

```
.
├── README.md                     ce fichier
├── docs/
│   ├── architecture.md           architecture finale, plan d'adressage, flux
│   ├── Dossier_technique.docx    dossier technique complet (Word)
│   ├── architecture.png          schéma d'architecture
│   ├── risques-controles.md      risques -> contrôles -> preuves
│   ├── tests-et-preuves.md       tests réalisés et résultats
│   └── reproduction.md           procédure de lancement / reproduction pas à pas
├── configs/                      fichiers de configuration (sans aucun secret)
│   ├── vm1-vpn/    wg0.conf.example, nftables.conf, 99-forward.conf
│   ├── vm2-bastion/ 01-hardening.conf, pam-sshd.md
│   ├── vm3-interne/ index.html, ufw-rules.md
│   ├── vm4-wazuh/  README.md
│   └── client/     client.conf.example
├── scripts/
│   ├── 01-vm1-wireguard-nftables.sh
│   ├── 02-vm2-bastion.sh
│   ├── 03-vm3-nginx-ufw.sh
│   ├── 04-vm4-wazuh-install.sh
│   ├── 05-install-wazuh-agent.sh
│   ├── 06-add-vpn-client.sh
│   └── tests/ tests-client.ps1, tests-serveurs.sh, test-detection-wazuh.sh
└── proofs/                       captures des tests (voir tests-et-preuves.md)
```

## Démarrage rapide

Détail complet dans [docs/reproduction.md](docs/reproduction.md). Résumé :

1. Créer le réseau AWS et les 4 instances Ubuntu 24.04 (section 1 de la procédure).
2. Sur chaque VM, cloner ce dépôt puis lancer le script correspondant, dans l'ordre :
   `01` (VM1) → `06` (un membre VPN) → `02` (VM2) → `03` (VM3) → `04` (VM4) → `05` (agents sur VM1, VM2, VM3).
3. Activer WireGuard sur son PC avec la configuration générée, puis lancer les tests (`scripts/tests/`).

## Tests et preuves principales

| Exigence | Résultat | Capture |
|---|---|---|
| Tunnel WireGuard fonctionnel | ping 10.8.0.1 sans perte, handshake récent | `proofs/01`, `proofs/02` |
| Bastion avec MFA | clé SSH puis `Verification code:` | `proofs/03` |
| Accès autorisé via VPN et bastion | session sur VM3, page Nginx servie | `proofs/04` |
| Accès direct refusé | SSH direct vers VM3 : `Connection timed out` | `proofs/04` |
| Règles de sécurité | politique `drop`, flux listés uniquement | `proofs/05` |
| Surface d'attaque externe | ports 80 et 443 filtrés | `proofs/06`, `proofs/07` |
| Trafic chiffré | paquets WireGuard illisibles | `proofs/08` |
| Événement dans Wazuh | alertes 5710 sur `vm2-bastion` | `proofs/09` |

## Sécurité du dépôt

- Aucune clé privée, aucun mot de passe et aucun secret MFA ne doivent être versionnés. Le fichier `.gitignore` bloque les formats usuels (`*.key`, `*.pem`, `cle_*`, `client-*.conf`, `.google_authenticator`).
- Les fichiers `*.example` contiennent des valeurs fictives entre chevrons (`<CLE_PRIVEE_...>`).
- Chaque membre utilise sa propre paire de clés WireGuard et sa propre adresse (`10.8.0.X`).

## Limites connues

- L'instance Wazuh est une `m7i-flex.large` (et non `t3.large`) pour rester dans le Free Tier AWS.
- Environnement de test : une seule zone de disponibilité, une seule VM par rôle, pas de haute disponibilité ni de sauvegarde.
- Les scripts de ce dépôt reprennent les commandes réellement exécutées pendant le projet, mais ne les ont pas remplacées : voir la note dans [docs/reproduction.md](docs/reproduction.md).

## Équipe

Oumaima ELANNAB (VM1 : VPN et pare-feu) · Majda EL-GTAY, coordinatrice (VM2 : bastion) · Amina AMJOUNE (VM3 : serveur interne) · Khadija ABELOUCH (VM4 : Wazuh) · Sarra BENKRIMI et Salma AZROU (agents Wazuh, tests finaux).
