# Règles UFW de VM3 (serveur interne)

    sudo ufw default deny incoming
    sudo ufw default allow outgoing
    sudo ufw allow from 10.0.2.103 to any port 22 proto tcp comment 'SSH depuis bastion VM2'
    sudo ufw allow from 10.0.2.103 to any port 80 proto tcp comment 'HTTP depuis bastion VM2'
    sudo ufw enable

## Security Group AWS de VM3 (`vm3-security-group`)
- Entrée HTTP (80) : source `10.0.2.103/32` (bastion) uniquement.
