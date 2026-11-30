# VM4 - Wazuh (manager + indexer + dashboard)

- Type d'instance : `m7i-flex.large` (8 Go de RAM). Le type `t3.large` prévu au départ a été refusé par le Free Tier.
- Installation : script officiel tout-en-un (`scripts/04-vm4-wazuh-install.sh`).
- Tableau de bord : `https://10.0.4.107` (port 443), accessible uniquement à travers le VPN (règle nftables VM1).
  Le certificat TLS est auto-signé : l'avertissement du navigateur est normal.
- Le mot de passe `admin` généré à la fin de l'installation **ne doit jamais être versionné** : le noter dans un gestionnaire de mots de passe.
