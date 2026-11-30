#!/usr/bin/env bash
# VM2 (vm2-bastion) : SSH durci + MFA TOTP (Google Authenticator) + journalisation.
# Usage : 1) lancer d'abord  google-authenticator  avec VOTRE utilisateur (voir ci-dessous)
#         2) sudo bash scripts/02-vm2-bastion.sh
# Garder une session ouverte pendant le test pour ne pas se verrouiller dehors.
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Lancer avec sudo."; exit 1; }
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
USER_NAME="${SUDO_USER:-ubuntu}"
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"

apt-get update -y
apt-get install -y libpam-google-authenticator rsyslog fail2ban

if [ ! -f "$USER_HOME/.google_authenticator" ]; then
  cat <<MSG
ARRÊT DE SÉCURITÉ : $USER_NAME n'a pas encore de MFA configuré.
Activer le MFA avant d'avoir un code vous verrouillerait dehors. Lancez d'abord, en tant que $USER_NAME :
    google-authenticator -t -d -f -r 3 -R 30 -W
puis scannez le QR code avec l'application et conservez les codes de secours (hors dépôt Git).
Relancez ensuite ce script.
MSG
  exit 1
fi

# PAM : remplacer l'authentification par mot de passe par le code TOTP
cp -n /etc/pam.d/sshd /etc/pam.d/sshd.orig
sed -i 's/^@include common-auth/#@include common-auth/' /etc/pam.d/sshd
grep -q 'pam_google_authenticator.so' /etc/pam.d/sshd || echo 'auth required pam_google_authenticator.so' >> /etc/pam.d/sshd

# SSH durci
install -m 644 "$REPO_DIR/configs/vm2-bastion/01-hardening.conf" /etc/ssh/sshd_config.d/01-hardening.conf
sshd -t                       # vérification de syntaxe avant redémarrage
systemctl restart ssh
systemctl enable --now rsyslog fail2ban

sshd -T | grep -E 'passwordauthentication|permitrootlogin|pubkeyauthentication|kbdinteractiveauthentication|authenticationmethods|maxauthtries|logingracetime|loglevel'
echo "OK. TEST : depuis un AUTRE terminal, ssh vers ce bastion doit demander 'Verification code:'."
