#!/usr/bin/env bash
# Vérifications côté serveurs. Usage : sudo bash scripts/tests/tests-serveurs.sh <vm1|vm2|vm3|vm4>
set -uo pipefail
ok(){ echo "[OK]   $*"; }; ko(){ echo "[ECHEC] $*"; }
case "${1:-}" in
  vm1)
    wg show | grep -q "latest handshake" && ok "WireGuard : handshake présent" || ko "aucun handshake (aucun client connecté ?)"
    nft list ruleset | grep -q "policy drop" && ok "nftables : politique drop active" || ko "nftables sans politique drop"
    sysctl -n net.ipv4.ip_forward | grep -q 1 && ok "ip_forward activé" || ko "ip_forward désactivé";;
  vm2)
    sshd -T | grep -q "^passwordauthentication no" && ok "SSH : mot de passe désactivé" || ko "mot de passe SSH actif"
    sshd -T | grep -q "^authenticationmethods publickey,keyboard-interactive" && ok "SSH : clé + MFA exigés" || ko "méthodes d'authentification incorrectes"
    grep -q pam_google_authenticator /etc/pam.d/sshd && ok "PAM : MFA actif" || ko "MFA absent de PAM";;
  vm3)
    systemctl is-active --quiet nginx && ok "Nginx actif" || ko "Nginx inactif"
    curl -s localhost | grep -q "Serveur interne" && ok "Page interne servie" || ko "page interne absente"
    ufw status | grep -q "Status: active" && ok "UFW actif" || ko "UFW inactif";;
  vm4)
    /var/ossec/bin/agent_control -l
    systemctl is-active --quiet wazuh-dashboard && ok "Dashboard Wazuh actif" || ko "dashboard inactif";;
  *) echo "Usage : $0 <vm1|vm2|vm3|vm4>"; exit 1;;
esac
