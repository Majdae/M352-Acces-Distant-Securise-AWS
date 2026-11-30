# Tests et preuves

Tests réalisés le 26 novembre 2026 sur l'infrastructure déployée. Commandes automatisées : `scripts/tests/`.

| # | Test | Commande | Résultat attendu | Résultat obtenu | Capture |
|---|---|---|---|---|---|
| 1 | Tunnel WireGuard (serveur) | `sudo wg show` sur VM1 | Pair présent, handshake récent | Pair 10.8.0.2/32, handshake 1 min 31 s, 660 o reçus / 476 o envoyés | `proofs/01` |
| 2 | Tunnel WireGuard (clients) | WireGuard actif + `ping 10.8.0.1` + SSH | Tunnel actif, 0 % de perte | Tunnel actif chez Khadija (10.8.0.5) et Salma (10.8.0.7) ; ping 4/4 | `proofs/01`, `proofs/02` |
| 3 | Bastion : MFA | `ssh` vers 10.0.2.103 | Demande `Verification code:` | Code demandé, session ouverte | `proofs/03` |
| 4 | Accès autorisé | `ssh -J ubuntu@10.0.2.103 ubuntu@10.0.3.178` puis `curl localhost` | Session sur VM3, page servie | Page « Serveur interne PFE » affichée | `proofs/04` |
| 5 | Accès direct refusé | `ssh ubuntu@10.0.3.178` (VPN actif, sans bastion) | Échec | `Connection timed out` | `proofs/04` |
| 6 | Règles de pare-feu | `sudo nft list ruleset` sur VM1 | Politique drop, flux listés | Chaînes input et forward en drop, NAT masquerade | `proofs/05` |
| 7 | Exposition externe | `Test-NetConnection 51.21.124.22 -Port 80` et `443` (VPN coupé) | Ports filtrés | `TcpTestSucceeded : False`, ping `TimedOut` | `proofs/06`, `proofs/07` |
| 8 | Trafic chiffré | Wireshark, filtre `udp.port == 51820` | Paquets illisibles | Paquets WireGuard « Transport Data », hexadécimal aléatoire | `proofs/08` |
| 9 | Détection Wazuh | Tentatives SSH avec utilisateur inexistant (`scripts/tests/test-detection-wazuh.sh`) | Alerte dans le dashboard | Règle 5710, niveau 5, agent `vm2-bastion`, 20:43 UTC | `proofs/09` |

## Lecture rapide des captures

- `proofs/01` : `wg show` côté serveur et client de Khadija (`vpn1`, 10.8.0.5).
- `proofs/02` : client de Salma (`MonVpn`, 10.8.0.7) avec ping 10.8.0.1 et connexion SSH.
- `proofs/03` : connexion au bastion avec code MFA et paramètres `sshd -T`.
- `proofs/04` : accès direct à VM3 en timeout, puis accès via le bastion et page Nginx.
- `proofs/05` : jeu de règles nftables.
- `proofs/06` et `proofs/07` : tests TCP des ports 80 et 443 depuis Internet.
- `proofs/08` : capture Wireshark du trafic WireGuard.
- `proofs/09` : alertes 5710 et synthèse sshd dans Wazuh (88 événements sshd sur 24 h, 4 échecs, 63 succès).

Note sur `proofs/04` : le premier `curl` de la capture contient une faute de frappe (commande collée deux fois) ; la seconde exécution est la bonne.
