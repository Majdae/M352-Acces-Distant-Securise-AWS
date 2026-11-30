#!/usr/bin/env bash
# VM1 (vm1-vpn) : WireGuard + routage IP + pare-feu nftables.
# Usage : sudo bash scripts/01-vm1-wireguard-nftables.sh
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Lancer avec sudo."; exit 1; }
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "[1/6] Installation des paquets"
apt-get update -y
apt-get install -y wireguard nftables

echo "[2/6] Activation du routage IP"
install -m 644 "$REPO_DIR/configs/vm1-vpn/99-forward.conf" /etc/sysctl.d/99-forward.conf
sysctl --system >/dev/null

echo "[3/6] Clés du serveur (créées une seule fois)"
if [ ! -f /etc/wireguard/server.key ]; then
  ( umask 077; wg genkey | tee /etc/wireguard/server.key | wg pubkey > /etc/wireguard/server.pub )
fi

echo "[4/6] Configuration wg0 (sans pair : les membres s'ajoutent avec 06-add-vpn-client.sh)"
if [ ! -f /etc/wireguard/wg0.conf ]; then
  ( umask 077
    cat > /etc/wireguard/wg0.conf <<CONF
[Interface]
Address = 10.8.0.1/24
ListenPort = 51820
PrivateKey = $(cat /etc/wireguard/server.key)
CONF
  )
fi
chmod 600 /etc/wireguard/wg0.conf
systemctl enable --now wg-quick@wg0

echo "[5/6] Pare-feu nftables"
install -m 755 "$REPO_DIR/configs/vm1-vpn/nftables.conf" /etc/nftables.conf
nft -c -f /etc/nftables.conf          # vérification de syntaxe avant application
systemctl enable --now nftables
systemctl restart nftables

echo "[6/6] Vérification"
wg show
nft list ruleset | head -40
echo
echo "Clé publique du serveur (à mettre dans les configs clients) :"
cat /etc/wireguard/server.pub
echo
echo "RAPPEL console AWS : route 0.0.0.0/0 de la table rt-prive vers l'interface réseau de VM1,"
echo "et désactiver le contrôle source/destination de VM1 (sinon le NAT/forward ne fonctionne pas)."
