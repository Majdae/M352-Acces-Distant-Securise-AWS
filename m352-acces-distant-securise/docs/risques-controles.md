# Risques, contrôles et preuves

| # | Risque / vulnérabilité | Contrôle mis en œuvre | Preuve |
|---|---|---|---|
| R1 | Services internes exposés directement sur Internet | Segmentation en 4 sous-réseaux ; seule VM1 a une IP publique ; nftables `drop` par défaut | `proofs/06`, `proofs/07` (ports 80 et 443 filtrés) ; `proofs/05` |
| R2 | Interception du trafic d'administration | Tunnel WireGuard chiffré | `proofs/08` (paquets illisibles dans Wireshark) |
| R3 | Accès non autorisé au tunnel | Authentification par clé publique WireGuard, une clé et une adresse par membre | `proofs/01`, `proofs/02` |
| R4 | Vol de mot de passe ou de clé SSH | SSH sans mot de passe + MFA TOTP au bastion | `proofs/03` |
| R5 | Attaque par force brute sur le bastion | `MaxAuthTries 3`, `LoginGraceTime 30`, fail2ban, journalisation VERBOSE | `proofs/03` (sshd -T) ; `proofs/09` |
| R6 | Mouvement latéral vers les serveurs internes | Accès à VM3 uniquement depuis le bastion (nftables forward, UFW, Security Group) | `proofs/04` (accès direct : timeout) |
| R7 | Attaque non détectée | Agents Wazuh sur VM1, VM2, VM3 ; manager sur VM4 | `proofs/09` (alertes 5710) |
| R8 | Reconnaissance du périmètre (scan de ports) | Paquets ignorés (`drop`) : un port fermé et une machine absente se ressemblent | `proofs/06`, `proofs/07` (TimedOut) |
| R9 | Secrets exposés dans les documents ou le dépôt | `.gitignore`, fichiers `*.example`, changement des secrets avant remise | `.gitignore` ; README |

## Risques résiduels

- Une seule VM par rôle : pas de haute disponibilité.
- Les mises à jour de sécurité d'Ubuntu (plusieurs dizaines en attente sur VM3) n'ont pas toutes été appliquées.
