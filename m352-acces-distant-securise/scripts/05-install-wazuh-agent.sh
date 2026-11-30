#!/usr/bin/env bash
# VM1, VM2, VM3 : installe l'agent Wazuh et l'enregistre auprès du manager (VM4).
# Usage : sudo bash scripts/05-install-wazuh-agent.sh <nom-agent>     ex : vm2-bastion
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Lancer avec sudo."; exit 1; }
AGENT_NAME="${1:?nom-agent (vm1-vpn, vm2-bastion ou vm3-interne)}"
MANAGER_IP="${WAZUH_MANAGER_IP:-10.0.4.107}"
VERSION="${WAZUH_AGENT_VERSION:-4.14.11}"
DEB="wazuh-agent_${VERSION}-1_amd64.deb"

wget -q "https://packages.wazuh.com/4.x/apt/pool/main/w/wazuh-agent/${DEB}"
WAZUH_MANAGER="$MANAGER_IP" WAZUH_AGENT_NAME="$AGENT_NAME" dpkg -i "./${DEB}"
systemctl daemon-reload
systemctl enable --now wazuh-agent
systemctl is-active wazuh-agent
echo "Vérifier sur VM4 :  sudo /var/ossec/bin/agent_control -l   (l'agent doit être 'Active')."
