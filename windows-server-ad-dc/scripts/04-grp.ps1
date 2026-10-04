# ------------------------------------------------------------------------------
# ETAPE 1 : Creation des Groupes Globaux
# ------------------------------------------------------------------------------
# Groupe des formateurs dans l'OU formateurs
New-ADGroup -Name "G_Formateurs" -GroupScope Global -GroupCategory Security -Path "OU=formateurs,OU=Angouleme,DC=simplon,DC=local" -Description "Groupe Global des formateurs"
Write-Host " -> [OK] Groupe 'G_Formateurs' cree !" -ForegroundColor Green

# Groupe des apprenants dans l'OU apprenants
New-ADGroup -Name "G_Apprenants" -GroupScope Global -GroupCategory Security -Path "OU=apprenants,OU=Angouleme,DC=simplon,DC=local" -Description "Groupe Global des apprenants"
Write-Host " -> [OK] Groupe 'G_Apprenants' cree !" -ForegroundColor Green

# ------------------------------------------------------------------------------
# ETAPE 2 : Ajout des utilisateurs dans leurs Groupes Globaux
# ------------------------------------------------------------------------------
# Ajout du formateur (Marc Dubois)
Add-ADGroupMember -Identity "G_Formateurs" -Members "mdubois"
Write-Host " -> [OK] Utilisateur 'mdubois' ajoute a G_Formateurs !" -ForegroundColor Green

# Ajout des 10 apprenants
$ListeApprenants = "lmartin", "ebernard", "tpetit", "crobert", "hrichard", "ldurand", "emoreau", "mlaurent", "asimon", "smichel"
Add-ADGroupMember -Identity "G_Apprenants" -Members $ListeApprenants
Write-Host " -> [OK] Les 10 apprenants ont ete ajoutes a G_Apprenants !" -ForegroundColor Green

# ------------------------------------------------------------------------------
# ETAPE 3 : Creation des Groupes Domaine Locaux (Les serrures d'acces)
# ------------------------------------------------------------------------------
# On place souvent les groupes DL à la racine de l'OU du site (Angouleme)
New-ADGroup -Name "DL_Dossier_Cours" -GroupScope DomainLocal -GroupCategory Security -Path "OU=Angouleme,DC=simplon,DC=local" -Description "Acces au dossier partagé Cours"
Write-Host " -> [OK] Groupe d'acces 'DL_Dossier_Cours' cree !" -ForegroundColor Green

New-ADGroup -Name "DL_Dossier_Corrections" -GroupScope DomainLocal -GroupCategory Security -Path "OU=Angouleme,DC=simplon,DC=local" -Description "Acces au dossier partagé Corrections"
Write-Host " -> [OK] Groupe d'acces 'DL_Dossier_Corrections' cree !" -ForegroundColor Green

# ------------------------------------------------------------------------------
# ETAPE 4 : Imbrication AGDLP (On met les badges dans les serrures)
# ------------------------------------------------------------------------------
# Le groupe G_Apprenants est glissé dans le groupe d'accès DL_Dossier_Cours
Add-ADGroupMember -Identity "DL_Dossier_Cours" -Members "G_Apprenants"
Write-Host " -> [OK] G_Apprenants imbrique dans DL_Dossier_Cours !" -ForegroundColor Green

# Le groupe G_Formateurs est glissé dans le groupe d'accès DL_Dossier_Corrections
Add-ADGroupMember -Identity "DL_Dossier_Corrections" -Members "G_Formateurs"
Write-Host " -> [OK] G_Formateurs imbrique dans DL_Dossier_Corrections !" -ForegroundColor Green