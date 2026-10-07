# Documentation Technique - Lab Simplon.local
## Phase 6 & 7 : Sécurisation OPNsense, Filtrage Web DNS et Matrice de Flux OpenVPN

---

## 1. Contextes & Objectifs

Cette étape vise à durcir le pare-feu **OPNsense** (le vigile de l'infrastructure), à centraliser le filtrage des requêtes web via un **DNS Sinkhole** et à isoler les utilisateurs distants (groupe `G_Apprenants`) connectés en **OpenVPN** en leur appliquant le principe du moindre privilège.

### Architecture Réseau Concernée
- **SRV-SIMPLON** (`10.0.10.10/24`) : Contrôleur de Domaine Active Directory, Serveur DNS maître.
- **OPNsense** (`LAN : 10.0.10.254/24 | WAN : DHCP / Pont`) : Routeur / Pare-feu, Serveur OpenVPN, Redirecteur DNS Unbound.
- **Plage VPN OpenVPN** (`10.0.20.0/24`) : Réseau dédié aux postes distants autorisés via RADIUS.
- **CLIENT-SIMPLON** (`10.0.10.20/24`) : Serveur/Client Debian 12 de production.
- **CLIENT-DISTANT** (`Debian 12`) : Poste nomade simulant le télétravail.

---

## 2. Phase 6 : Maintenance, Sauvegarde & Hardening d'OPNsense

### 2.1. Stratégie de Sauvegarde (Backup)
Avant toute mise à jour ou modification majeure de la configuration :
1. **Instantannée VirtualBox (Snapshot) :** 
   - Arrêt propre de la machine virtuelle OPNsense (`Option 6 - Halt system`).
   - Prise de snapshot VirtualBox nommé : `Avant_MAJ_OPNsense`.
2. **Export de la configuration XML :**
   - Navigation vers `Système > Configuration > Sauvegardes`.
   - Action : Téléchargement du fichier de configuration complet (`.xml`).

### 2.2. Mise à jour du Firmware
- **Menu :** `Système > Firmware > Statut`
- **Action :** Exécution de la vérification des mises à jour (`Check for updates`), puis application des correctifs (`Update now`).
- **Validation :** Redémarrage du pare-feu et vérification de la dernière version stable installée.

### 2.3. Durcissement d'Accès (Hardening)
- **Compte Administrateur :** Changement du mot de passe `root` par défaut (`Système > Accès > Utilisateurs`).
- **Interface GUI Web :**
  - Activation stricte du HTTPS (`Système > Paramètres > Administration`).
  - Cocher la case `Désactiver la redirection web` (blocage du port HTTP 80).
- **Vérification des règles WAN :**
  - Contrôle dans `Pare-feu > Règles > WAN` qu'aucun flux d'administration (ports TCP/80, 443, 22) n'est exposé vers l'extérieur.
  - Seul le port UDP 1194 (OpenVPN) reste autorisé sur le WAN.

---

## 3. Phase 7 : Filtrage Web & Redirecteur DNS (Sinkhole)

### 3.1. Configuration du Redirecteur DNS (SRV-SIMPLON)
Pour centraliser la résolution, toutes les requêtes externes non connues du DNS Windows Server (`10.0.10.10`) sont redirigées vers OPNsense (`10.0.10.254`).

**Commande PowerShell (exécutée sur SRV-SIMPLON) :**
```powershell
Add-DnsServerForwarder -IPAddress "10.0.10.254" -PassThru
```

### 3.2. Activation du Filtrage DNS Unbound sur OPNsense
1. Navigation vers `Services > Unbound DNS > Liste de blocage`.
2. Cocher **Activer**.
3. Sélection de la liste : **StevenBlack List** (Bloque pubs, malwares et tracking).
4. Application des modifications.

### 3.3. Validation du DNS Sinkhole
Lorsqu'un client tente de résoudre un domaine interdit (ex: `doubleclick.net`), OPNsense intercepte la requête et renvoie l'adresse IP de bouclage `127.0.0.1`.

**Test d'un domaine bloqué depuis `CLIENT-SIMPLON` :**
```bash
ping -c 2 doubleclick.net
```
*Résultat attendu :*
```text
PING doubleclick.net (127.0.0.1) 56(84) bytes of data.
64 bytes from localhost (127.0.0.1): icmp_seq=1 ttl=64 time=0.038 ms
```

---

## 4. Phase 8 : Isolation & Matrice de Filtrage des Flux OpenVPN

### 4.1. Création des Alias sur OPNsense (`Pare-feu > Alias`)

| Nom de l'Alias | Type | Contenu | Description |
| :--- | :--- | :--- | :--- |
| `A_SERVEURS_APPRENANTS` | Hôte(s) | `10.0.10.10`, `10.0.10.20` | Serveurs internes autorisés aux apprenants |
| `A_PORTS_SERVICES` | Port(s) | `53` (DNS), `445` (SMB), `88` (Kerberos), `389` (LDAP) | Services réseau indispensables |

### 4.2. Configuration des Règles de Pare-feu (`Pare-feu > Règles > OpenVPN`)

Les règles sont évaluées de haut en bas (la première règle matchée s'applique) :

1. **Règle 1 (Pass) - Services Internes :**
   - **Action :** Pass
   - **Source :** `OpenVPN net` (`10.0.20.0/24`)
   - **Destination :** `A_SERVEURS_APPRENANTS`
   - **Port :** `A_PORTS_SERVICES`
2. **Règle 2 (Pass) - Navigation Web Internet :**
   - **Action :** Pass
   - **Source :** `OpenVPN net`
   - **Destination :** `Invert Destination` -> `LAN net` (`10.0.10.0/24`)
   - **Port :** HTTP / HTTPS (`80, 443`)
3. **Règle 3 (Block) - Durcissement GUI / Administration :**
   - **Action :** Block
   - **Source :** `OpenVPN net`
   - **Destination :** `This Firewall` (IPs d'OPNsense)
   - **Port :** `ANY`

---

## 5. Matrice de Validation Globale

| Composant | Commande / Test | Résultat Attendu | Statut |
| :--- | :--- | :--- | :--- |
| **Résolution AD Local** | `nslookup srv-simplon.simplon.local 10.0.10.10` | IP `10.0.10.10` retournée | **VALIDÉ** |
| **Filtrage Web DNS** | `ping doubleclick.net` | Redirection vers `127.0.0.1` | **VALIDÉ** |
| **Accès Partage SMB VPN** | `smbclient //10.0.10.20/cours -U "simplon\lmartin"` | Authentification & accès au dossier | **VALIDÉ** |
| **Isolation OPNsense GUI** | `nc -zvw3 10.0.10.254 443` (depuis le VPN) | `Connection refused` / `Timeout` | **VALIDÉ** |

---
*Documentation rédigée le 07/10/2026 - Administrateur Lab Simplon.local*