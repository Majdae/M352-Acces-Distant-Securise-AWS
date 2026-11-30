# Tests depuis le PC d'un membre (Windows PowerShell).
# Usage : .\tests-client.ps1 -Phase sans-vpn   (VPN désactivé)
#         .\tests-client.ps1 -Phase avec-vpn -Key "$env:USERPROFILE\.ssh\cle_prenom"
param(
  [ValidateSet("sans-vpn","avec-vpn")][string]$Phase = "sans-vpn",
  [string]$Key = "$env:USERPROFILE\.ssh\cle_prenom",
  [string]$VpnPublicIp = "51.21.124.22"
)
if ($Phase -eq "sans-vpn") {
  Write-Host "== Exposition externe : les ports 80 et 443 doivent être FILTRÉS ==" -ForegroundColor Cyan
  Test-NetConnection -ComputerName $VpnPublicIp -Port 80
  Test-NetConnection -ComputerName $VpnPublicIp -Port 443
} else {
  Write-Host "== Tunnel : ping de la passerelle VPN ==" -ForegroundColor Cyan
  ping 10.8.0.1
  Write-Host "== Accès via VPN vers VM1 (autorisé) ==" -ForegroundColor Cyan
  ssh -i $Key ubuntu@10.8.0.1 "hostname; sudo wg show"
  Write-Host "== Accès DIRECT à VM3 sans bastion (doit échouer : Connection timed out) ==" -ForegroundColor Cyan
  ssh -i $Key -o ConnectTimeout=8 -o BatchMode=yes ubuntu@10.0.3.178 "echo ACCES-DIRECT-NON-ATTENDU"
  Write-Host "== Accès via le bastion (autorisé, avec MFA) ==" -ForegroundColor Cyan
  ssh -i $Key -J ubuntu@10.0.2.103 ubuntu@10.0.3.178 "curl -s localhost"
}
