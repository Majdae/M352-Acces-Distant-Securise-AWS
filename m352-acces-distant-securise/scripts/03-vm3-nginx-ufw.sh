#!/usr/bin/env bash
# VM3 (vm3-interne) : serveur Nginx + pare-feu UFW (liste blanche : bastion uniquement).
# Usage : sudo BASTION_IP=10.0.2.103 bash scripts/03-vm3-nginx-ufw.sh
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Lancer avec sudo."; exit 1; }
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BASTION_IP="${BASTION_IP:-10.0.2.103}"

apt-get update -y
apt-get install -y nginx rsyslog ufw
install -m 644 "$REPO_DIR/configs/vm3-interne/index.html" /var/www/html/index.html
systemctl enable --now nginx
curl -s http://localhost

# Garde-fou : ne pas s'enfermer dehors
SSH_FROM="${SSH_CLIENT%% *}"
if [ -n "${SSH_FROM:-}" ] && [ "$SSH_FROM" != "$BASTION_IP" ]; then
  echo "ATTENTION : vous êtes connecté depuis $SSH_FROM, pas depuis le bastion ($BASTION_IP)."
  echo "Activer UFW couperait votre session. Passez par le bastion (ssh -J ubuntu@10.0.2.103 ubuntu@10.0.3.178)."
  exit 1
fi

ufw default deny incoming
ufw default allow outgoing
ufw allow from "$BASTION_IP" to any port 22 proto tcp comment 'SSH depuis bastion VM2'
ufw allow from "$BASTION_IP" to any port 80 proto tcp comment 'HTTP depuis bastion VM2'
ufw --force enable
ufw status verbose
echo "Security Group AWS : n'autoriser le port 80 que depuis ${BASTION_IP}/32."
