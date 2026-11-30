#!/usr/bin/env bash
# VM4 (vm4-wazuh) : Wazuh tout-en-un (manager + indexer + dashboard). Durée : 15 à 20 minutes.
# Usage : sudo bash scripts/04-vm4-wazuh-install.sh
# Le mot de passe admin affiché à la fin ne doit JAMAIS être versionné.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Lancer avec sudo."; exit 1; }
apt-get update -y
apt-get install -y curl rsyslog
curl -sO https://packages.wazuh.com/4.x/wazuh-install.sh
bash ./wazuh-install.sh -a
systemctl status wazuh-dashboard --no-pager | head -5
echo "Tableau de bord : https://10.0.4.107 (via le VPN). Notez le mot de passe admin dans un gestionnaire de mots de passe."
