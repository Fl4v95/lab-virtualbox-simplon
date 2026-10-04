Install-WindowsFeature -Name NPAS -IncludeManagementTools
Write-Host " -> [OK] Role NPS installe avec succes !" -ForegroundColor Green

# On demande à PowerShell de patienter 5 secondes le temps que le service démarre bien en arrière-plan
Start-Sleep -Seconds 5

# netsh est un outil réseau intégré à Windows pour configurer NPS
netsh nps add registeredserver
Write-Host " -> [OK] Le serveur a maintenant le droit de lire les mots de passe !" -ForegroundColor Green

New-NpsRadiusClient -Name "OPNsense-PareFeu" -Address "10.0.10.254" -SharedSecret "MonSecretRadius2026!"
Write-Host " -> [OK] OPNsense est declare et relie a NPS !" -ForegroundColor Green

New-NpsNetworkPolicy -Name "Acces OPNsense Apprenants" -UserCondition "MATCH 'UserGroup=SIMPLON\G_Apprenants'" -GrantAccess $true
Write-Host " -> [OK] La regle d'acces pour les apprenants est creee !" -ForegroundColor Green