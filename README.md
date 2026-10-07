# 🏗️ Laboratoire Réseau & Système Centralisé (`simplon.local`)

L'objectif de ce projet est de construire de zéro l'infrastructure informatique complète d'une école (ou d'une entreprise), en faisant cohabiter les mondes **Windows** et **Linux**, tout en sécurisant les accès internes et distants (télétravail).

---

## 📖 Le concept (expliqué simplement)

Imaginez une grande école très sécurisée. Ce laboratoire reproduit exactement ce fonctionnement :
* **Le Serveur Windows (`srv-simplon`) :** C'est lui qui possède le grand carnet d'adresses de l'école (`simplon.local`). Il connaît tous les élèves, les professeurs, gère le réseau (DHCP/DNS) et contrôle qui a le droit d'entrer ou d'accéder aux ressources.
* **Le Serveur/Client Linux (`debian-srv` / `CLIENT-SIMPLON`) :** C'est la machine de travail de la salle de cours. Elle délègue l'authentification à la Direction (Active Directory) pour laisser entrer un utilisateur.
* **Le Pare-feu OPNsense (Le Vigile) :** Il surveille la porte d'entrée du réseau. Il filtre le trafic, interroge Active Directory via RADIUS/NPS pour valider les connexions VPN et bloque l'accès aux sites web malveillants/indésirables via son puit DNS.
* **Le Client Linux Distant (`CLIENT-DISTANT`) :** Une machine distante simulant un apprenant en télétravail qui monte un tunnel sécurisé (OpenVPN) pour accéder uniquement aux services autorisés.

---

## 🖥️ L'Architecture du Laboratoire

| Machine / Composant | Rôle dans le réseau | Adresse IP / Sous-réseau | Système d'exploitation |
| :--- | :--- | :--- | :--- |
| **srv-simplon** | Contrôleur de Domaine (AD DS), DNS, NPS (RADIUS), DHCP | `10.0.10.10/24` | Windows Server 2022 |
| **OPNsense** | Routeur, Pare-feu, Passerelle OpenVPN, Client RADIUS, DNS Sinkhole | `10.0.10.254/24` (LAN) / Accès par pont (WAN) | FreeBSD (OPNsense) |
| **debian-srv** | Machine cliente/serveur de fichiers liée au domaine | `10.0.10.20/24` (DHCP Dynamique) | Linux Debian 12 |
| **Plage VPN OpenVPN** | Tunnel virtuel pour les apprenants distants | `10.0.20.0/24` | Tunnel OpenVPN |
| **CLIENT-DISTANT** | Poste distant de test (Simulation Télétravail) | IP externe (Accès par pont) | Linux Debian 12 |

---

## 🛠️ Ce qui a été mis en place (État actuel)

Le laboratoire est pleinement fonctionnel et intègre les technologies suivantes :

### 1. L'Annuaire Centralisé (Active Directory / AD DS)
Le cœur du réseau s'appelle `simplon.local`. Tous les utilisateurs sont créés ici.
* **Méthode utilisée :** L'approche **AGDLP** (norme de sécurité professionnelle).
  * Groupes Globaux ("Badges") : `G_Apprenants` et `G_Formateurs`.
  * Groupes Domaine Locaux ("Serrures") : `DL_Dossier_Cours`.

### 2. Le Partage de Fichiers avec accès restreint (SMB)
Un dossier `cours` est stocké sur le serveur Windows.
* Seuls les membres du groupe `DL_Dossier_Cours` peuvent y accéder.
* **Interopérabilité :** Ce dossier est monté dans la machine Linux (`/mnt/cours`).

### 3. L'intégration de Linux au domaine Windows (`realmd` / `sssd`)
La machine Debian est intégrée au domaine `simplon.local`.
* **Sécurité :** Règle de restriction d'ouverture de session sur la machine Linux aux seuls membres du groupe `G_Apprenants`.

### 4. L'Authentification Réseau Centralisée (NPS / RADIUS)
Le pare-feu OPNsense délègue la gestion des accès distants au serveur Windows.
* Lorsqu'une tentative de connexion VPN survient, OPNsense interroge le service **NPS (Network Policy Server)** de Windows Server via le protocole RADIUS.

### 5. Accès Distant Sécurisé (OpenVPN)
Mise en place d'un tunnel VPN routé pour les apprenants en télétravail :
* **Autorité de Certification (CA) :** CA interne `CA-Simplon` et certificat serveur dédié sur OPNsense.
* **Plage réseau dédiée :** Attribution des adresses dans le sous-réseau `10.0.20.0/24`.
* **Authentification centralisée :** Validation du compte AD (`lmartin`) via NPS/RADIUS lors de la poignée de main OpenVPN.

### 6. Centralisation des Services Réseaux (DHCP & DNS)
* **Étendue dynamique :** Distribution des IPs (`10.0.10.0/24`) aux clients du LAN via Windows Server.
* **Mises à jour dynamiques DNS sécurisées :** Enregistrement automatique des clients Linux (A et PTR) dans l'Active Directory grâce à un compte de service DHCP dédié.

### 7. Sécurisation et Hardening OPNsense
* **Sauvegardes :** Stratégie de Snapshots VirtualBox et exports de configuration XML (`Avant_MAJ_OPNsense`).
* **Durcissement :** Redirection HTTP désactivée, accès HTTPS uniquement sur le LAN, modification du mot de passe `root` et fermeture des accès web/SSH sur le WAN.

### 8. Filtrage Web DNS & Isolation des Flux OpenVPN
* **DNS Sinkhole :** Le DNS Windows redirige les requêtes externes vers OPNsense (Unbound DNS) qui applique la liste noire *StevenBlack*. Les domaines indésirables sont renvoyés vers `127.0.0.1`.
* **Matrice de Flux OpenVPN (Moindre privilège) :** Utilisation d'**Alias OPNsense** (`A_SERVEURS_APPRENANTS`, `A_PORTS_SERVICES`) pour limiter l'accès des clients VPN au strict nécessaire (DNS, SMB, LDAP, Kerberos), tout en bloquant l'accès à la GUI d'administration OPNsense (`This Firewall`).

---

## 🧪 Validations & Incidents de parcours

1. **Phase 4 (OpenVPN) - Problème de flux WAN :** Résolution d'un blocage d'initialisation du tunnel en ajoutant une règle d'autorisation `Pass` sur l'interface **WAN** d'OPNsense pour le protocole **UDP (port 1194)** (`Initialization Sequence Completed`).
2. **Phase 5 (DNS) - Erreur d'enregistrement Linux :** Erreur `NXDOMAIN` résolue en configurant `/etc/dhcp/dhclient.conf` pour forcer l'envoi du nom d'hôte (`send host-name = gethostname();`) et en utilisant un compte de service côté Serveur DHCP Windows.
3. **Phase 7 (Filtrage DNS) :** Validation du Sinkhole par un `ping doubleclick.net` retournant l'adresse IP `127.0.0.1`.
4. **Phase 8 (Isolation VPN) :** Validation de l'accès au partage SMB (`smbclient`) et blocage vérifié des accès d'administration vers OPNsense (`nc -zvw3 10.0.10.254 443`).

---

## 📁 Documentation du Projet

Les procédures détaillées étape par étape sont disponibles dans ce dépôt :

| Fichier | Description |
| :--- | :--- |
| `01-active-directory-agdlp.pdf` | Déploiement AD DS, création des OU et stratégie AGDLP. |
| `02-integration-debian-domain.pdf` | Jonction de Debian au domaine avec `realmd` et `sssd`. |
| `03-nps-radius-opnsense.pdf` | Configuration du rôle NPS et du client RADIUS OPNsense. |
| `04-openvpn-configuration.pdf` | Création de la CA, du certificat serveur et de l'instance VPN. |
| `05-test-validation-vpn.pdf` | Procédure de test client distant, transfert SCP et troubleshooting WAN. |
| `06_Configuration_DHCP_DNS.md` | Centralisation du DHCP, zone inversée DNS et mises à jour dynamiques Linux. |
| `07_Securisation_Filtrage_OPNsense.md` | Hardening OPNsense, Filtrage Web DNS Sinkhole et Matrice de flux OpenVPN. |

---

## ⚙️ Automatisation (PowerShell)

Les étapes de création d'utilisateurs, de groupes AGDLP, de partages réseau et de stratégies NPS ont été scriptées en **PowerShell** afin de permettre un redéploiement rapide de l'infrastructure.