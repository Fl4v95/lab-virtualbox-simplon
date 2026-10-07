# 🏗️ Laboratoire Réseau & Système Centralisé

L'objectif de ce projet est de construire de zéro l'infrastructure informatique complète d'une école (ou d'une entreprise), en faisant cohabiter les mondes **Windows** et **Linux**, tout en sécurisant les accès internes et distants (télétravail).

---

## 📖 Le concept (expliqué simplement)

Imaginez une grande école très sécurisée. Ce laboratoire reproduit exactement ce fonctionnement :
* **Le Serveur Windows (La Direction) :** C'est lui qui possède le grand carnet d'adresses de l'école (`simplon.local`). Il connaît tous les élèves, les professeurs, et gère qui a le droit d'entrer ou d'accéder aux salles et dossiers.
* **Le Serveur Linux Debian (La Salle de classe) :** C'est l'ordinateur sur lequel les élèves viennent travailler sur place. Il demande l'autorisation à la Direction pour laisser entrer quelqu'un.
* **Le Pare-feu OPNsense (Le Vigile) :** Il surveille la porte d'entrée de l'école. Quand quelqu'un veut entrer depuis Internet via VPN ou sur le réseau local, le vigile interroge la Direction via RADIUS/NPS pour vérifier ses identifiants avant de lui ouvrir le passage.
* **Le Client Linux Distant (L'Apprenant en Télétravail) :** Une machine située à l'extérieur du réseau qui monte un tunnel sécurisé (OpenVPN) pour travailler à distance comme s'il était sur place.

---

## 🖥️ L'Architecture du Laboratoire

| Machine / Composant | Rôle dans le réseau | Adresse IP / Sous-réseau | Système d'exploitation |
| :--- | :--- | :--- | :--- |
| **srv-simplon** | Contrôleur de Domaine (AD DS), DNS, NPS (RADIUS), DHCP | `10.0.10.10/24` | Windows Server 2022 |
| **OPNsense** | Routeur, Pare-feu, Passerelle OpenVPN, Client RADIUS | `10.0.10.254/24` (LAN) / Accès par pont (WAN) | FreeBSD (OPNsense) |
| **debian-srv** | Machine cliente/serveur de fichiers liés au domaine | `10.0.10.20/24` (Dynamique) | Linux Debian 12 |
| **Plage VPN OpenVPN** | Tunnel virtuel pour les apprenants distants | `10.0.20.0/24` | Tunnel OpenVPN |
| **SRV-LNX-MONITOR** | Posté distant de test (Simulation Télétravail) | IP externe (Accès par pont) | Linux Debian 12 |

---

## 🛠️ Ce qui a été mis en place (État actuel)

Le laboratoire est pleinement fonctionnel et intègre les technologies suivantes :

### 1. L'Annuaire Centralisé (Active Directory / AD DS)
Le cœur du réseau s'appelle `simplon.local`. Tous les utilisateurs sont créés ici.
* **Pourquoi ?** Pour que les utilisateurs n'aient qu'un seul identifiant et un seul mot de passe pour accéder à tout le réseau.
* **Méthode utilisée :** L'approche **AGDLP** (norme de sécurité professionnelle).
  * Groupes Globaux ("Badges") : `G_Apprenants` et `G_Formateurs`.
  * Groupes Domaine Locaux ("Serrures") : `DL_Dossier_Cours`.

### 2. Le Partage de Fichiers avec accès restreint (SMB)
Un dossier `cours` est stocké sur le serveur Windows.
* Seuls les membres du groupe `DL_Dossier_Cours` peuvent y accéder.
* **Interopérabilité :** Ce dossier est monté dans la machine Linux (`/mnt/cours`). Les apprenants sur Linux accèdent directement aux fichiers Windows.

### 3. L'intégration de Linux au domaine Windows (realmd / sssd)
La machine Debian est intégrée au domaine `simplon.local`.
* **Sécurité :** Une règle restreint l'ouverture de session sur la machine Linux aux seuls membres du groupe `G_Apprenants`.

### 4. L'Authentification Réseau Centralisée (NPS / RADIUS)
Le pare-feu OPNsense délègue la gestion des accès distants au serveur Windows.
* Lorsqu'une tentative de connexion survient, OPNsense interroge le service **NPS (Network Policy Server)** de Windows Server via le protocole RADIUS.

### 5. Accès Distant Sécurisé (OpenVPN)
Mise en place d'un tunnel VPN routé pour les apprenants en télétravail :
* **Autorité de Certification (CA) :** Création d'une CA interne `CA-Simplon` et d'un certificat serveur dédié sur OPNsense.
* **Plage réseau dédiée :** Les clients distants reçoivent une IP dans le sous-réseau `10.0.20.0/24`.
* **Authentification centralisée :** Validation du compte AD (`lmartin`) via NPS/RADIUS lors de la poignée de main OpenVPN.

### 6. Centralisation des Services Réseaux (DHCP & DNS)
L'adressage IP et la résolution de noms sont pilotés par Windows Server :
* **Étendue dynamique :** Distribution des IPs (`10.0.10.0/24`) aux clients du LAN.
* **Mises à jour dynamiques DNS sécurisées :** Enregistrement automatique des clients Linux (A et PTR) dans l'Active Directory grâce à un compte de service DHCP dédié.

### 7. Sécurisation et Maintenance du Pare-feu (OPNsense)
Application des bonnes pratiques de sécurité sur l'équipement de bordure :
* **Sauvegardes :** Stratégie de snapshots et backup XML de la configuration.
* **Hardening :** Désactivation du HTTP, restriction de l'administration au HTTPS sur le LAN uniquement, mise à jour du firmware.

---

## 🧪 Validations & Incidents de parcours

Plusieurs phases de tests et de "Troubleshooting" ont permis de consolider l'infrastructure :

1. **Phase 4 (OpenVPN) - Problème de flux WAN :** Résolution d'un blocage d'initialisation du tunnel en ajoutant une règle d'autorisation `Pass` sur l'interface **WAN** d'OPNsense pour le protocole **UDP (port 1194)**. Succès de la connexion (`Initialization Sequence Completed`).
2. **Phase 5 (DNS) - Erreur d'enregistrement Linux :** Erreur `NXDOMAIN` constatée sur le client Debian. Résolution en configurant le fichier `/etc/dhcp/dhclient.conf` pour forcer l'envoi du nom d'hôte (`send host-name = gethostname();`) et en utilisant un compte de service côté Serveur DHCP Windows.
3. **Phase 6 (Sécurité OPNsense) :** Validation de l'étanchéité du pare-feu en vérifiant l'impossibilité d'accéder à l'interface d'administration web depuis l'interface WAN.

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
| `07_Securisation_MAJ_OPNsense.md` | Stratégie de sauvegarde, mise à jour du système et durcissement des accès. |

---

## ⚙️ Automatisation (PowerShell)

Les étapes de création d'utilisateurs, de groupes AGDLP, de partages réseau et de stratégies NPS ont été scriptées en **PowerShell** afin de permettre un redéploiement rapide de l'infrastructure.
```eof

Ton `README.md` est désormais parfaitement à jour et reflète l'excellent travail de fond que tu as réalisé sur les services réseaux et la sécurité. 

As-tu pu valider les tests de la phase 6 de ton côté ? Dis-moi ce que tu souhaites aborder pour la suite de ton lab !