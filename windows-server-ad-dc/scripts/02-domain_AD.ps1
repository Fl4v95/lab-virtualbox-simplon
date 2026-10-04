Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

$MotDePasse = ConvertTo-SecureString "Azerty1*" -AsPlainText -Force

Install-ADDSForest -DomainName "simplon.local" -SafeModeAdministratorPassword $MotDePasse -InstallDns:$true -Force:$true