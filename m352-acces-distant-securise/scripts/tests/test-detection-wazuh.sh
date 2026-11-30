#!/usr/bin/env bash
# Génère des tentatives SSH échouées sur le bastion pour tester la détection Wazuh.
# À lancer depuis VM1 (ou un poste dans le VPN), uniquement sur l'infrastructure du projet.
# Résultat attendu dans le dashboard (Threat Hunting) : règle 5710 "sshd: Attempt to login using a
# non-existent user", agent vm2-bastion.
BASTION="${1:-10.0.2.103}"
for i in 1 2 3 4 5; do
  ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=no "utilisateur_inexistant_$i@$BASTION" true 2>/dev/null
  sleep 2
done
echo "Terminé : vérifier les alertes dans Wazuh (dernières 15 minutes, agent vm2-bastion)."
