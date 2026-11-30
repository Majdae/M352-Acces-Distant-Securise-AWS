#!/usr/bin/env bash
# VM1 : ajoute un membre au VPN avec SA PROPRE clé et SA PROPRE adresse.
# Usage : sudo bash scripts/06-add-vpn-client.sh <nom> <numero>     ex : prenom 5  -> 10.8.0.5
# Le fichier client généré contient une clé PRIVÉE : le transmettre au membre de façon sûre,
# puis le supprimer du serveur. Ne jamais le versionner.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Lancer avec sudo."; exit 1; }
NAME="${1:?nom du membre}"; NUM="${2:?numéro 2-254}"
[[ "$NUM" =~ ^[0-9]+$ ]] && [ "$NUM" -ge 2 ] && [ "$NUM" -le 254 ] || { echo "Numéro invalide (2-254)"; exit 1; }
SERVER_IP="${SERVER_PUBLIC_IP:-51.21.124.22}"
IP="10.8.0.$NUM"
grep -q "AllowedIPs = $IP/32" /etc/wireguard/wg0.conf && { echo "$IP est déjà utilisée."; exit 1; }

umask 077
PRIV="$(wg genkey)"; PUB="$(echo "$PRIV" | wg pubkey)"
cat >> /etc/wireguard/wg0.conf <<CONF

# membre : $NAME
[Peer]
PublicKey = $PUB
AllowedIPs = $IP/32
CONF
wg syncconf wg0 <(wg-quick strip wg0)

OUT="client-$NAME.conf"
cat > "$OUT" <<CONF
[Interface]
PrivateKey = $PRIV
Address = $IP/32

[Peer]
PublicKey = $(cat /etc/wireguard/server.pub)
Endpoint = $SERVER_IP:51820
AllowedIPs = 10.8.0.0/24, 10.0.0.0/16
PersistentKeepalive = 25
CONF
echo "Membre $NAME ajouté ($IP). Config client : $(pwd)/$OUT (secret : à transmettre puis supprimer)."
