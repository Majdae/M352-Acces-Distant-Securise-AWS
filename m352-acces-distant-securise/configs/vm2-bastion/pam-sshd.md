# Modification de /etc/pam.d/sshd (VM2)

1. Commenter la ligne d'authentification par mot de passe :

       #@include common-auth

2. Ajouter à la fin du fichier :

       auth required pam_google_authenticator.so

Résultat : après la clé SSH, le bastion demande le code TOTP à 6 chiffres
(`Verification code:`). Le script `scripts/02-vm2-bastion.sh` applique ces deux changements.
