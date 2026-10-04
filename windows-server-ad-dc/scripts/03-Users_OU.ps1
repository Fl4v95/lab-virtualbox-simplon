New-ADOrganizationalUnit -Name "Angouleme" -Path "DC=simplon,DC=local" -ProtectedFromAccidentalDeletion $false
New-ADOrganizationalUnit -Name "formateurs" -Path "OU=Angouleme,DC=simplon,DC=local" -ProtectedFromAccidentalDeletion $false
New-ADOrganizationalUnit -Name "apprenants" -Path "OU=Angouleme,DC=simplon,DC=local" -ProtectedFromAccidentalDeletion $false

$MotDePasse = ConvertTo-SecureString "Azerty1*" -AsPlainText -Force

# 1. Création du Formateur
New-ADUser `
    -Name "Marc DUBOIS" `
    -GivenName "Marc" `
    -Surname "DUBOIS" `
    -SamAccountName "mdubois" `
    -UserPrincipalName "mdubois@simplon.local" `
    -Path "OU=formateurs,OU=Angouleme,DC=simplon,DC=local" `
    -AccountPassword $MotDePasse `
    -Enabled $true `
    -ChangePasswordAtLogon $false `
    -Description "Formateur Principal - Centre Angouleme"

# 2. Liste des 10 Apprenants
$Apprenants = @(
    @{ Prenom = "Lucas";   Nom = "MARTIN";   User = "lmartin" },
    @{ Prenom = "Emma";    Nom = "BERNARD";  User = "ebernard" },
    @{ Prenom = "Thomas";  Nom = "PETIT";    User = "tpetit" },
    @{ Prenom = "Chloe";   Nom = "ROBERT";   User = "crobert" },
    @{ Prenom = "Hugo";    Nom = "RICHARD";  User = "hrichard" },
    @{ Prenom = "Lea";     Nom = "DURAND";   User = "ldurand" },
    @{ Prenom = "Enzo";    Nom = "MOREAU";   User = "emoreau" },
    @{ Prenom = "Manon";   Nom = "LAURENT";  User = "mlaurent" },
    @{ Prenom = "Antoine"; Nom = "SIMON";    User = "asimon" },
    @{ Prenom = "Sarah";   Nom = "MICHEL";   User = "smichel" }
)

# Création en boucle des apprenants
foreach ($A in $Apprenants) {
    New-ADUser `
        -Name "$($A.Prenom) $($A.Nom)" `
        -GivenName $A.Prenom `
        -Surname $A.Nom `
        -SamAccountName $A.User `
        -UserPrincipalName "$($A.User)@simplon.local" `
        -Path "OU=apprenants,OU=Angouleme,DC=simplon,DC=local" `
        -AccountPassword $MotDePasse `
        -Enabled $true `
        -ChangePasswordAtLogon $false `
        -Description "Apprenant - Centre Angouleme"
}