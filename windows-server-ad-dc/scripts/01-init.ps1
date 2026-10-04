# 1. Desactivation du pare-feu
Set-NetFirewallProfile -Profile Domain,Private,Public -Enabled False
Write-Host " -> [OK] Pare-feu desactive avec succes !" -ForegroundColor Green

# 2. Detection de la carte reseau active
$Carte = (Get-NetAdapter | Where-Object Status -eq "Up" | Select-Object -First 1).Name

# 3. Configuration de l'IP fixe (10.0.10.10) et de la passerelle (10.0.10.1)
New-NetIPAddress -InterfaceAlias $Carte -IPAddress "10.0.10.10" -PrefixLength 24 -DefaultGateway "10.0.10.1"
Write-Host " -> [OK] IP fixe et passerelle attribuees !" -ForegroundColor Green

# 4. Configuration du DNS vers lui-meme (127.0.0.1)
Set-DnsClientServerAddress -InterfaceAlias $Carte -ServerAddresses "127.0.0.1"
Write-Host " -> [OK] DNS redirige vers 127.0.0.1 !" -ForegroundColor Green

# 5. Renommage du serveur en 'srv-simplon'
Rename-Computer -NewName "srv-simplon" -Force
Write-Host " -> [OK] Serveur renomme !" -ForegroundColor Green

# 6. Attente de 5 secondes puis redemarrage
Write-Host " -> Redemarrage automatique du serveur dans 5 secondes..." -ForegroundColor Yellow
Start-Sleep -Seconds 5
Restart-Computer