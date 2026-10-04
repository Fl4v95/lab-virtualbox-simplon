# 🏗️ Laboratoire Réseau & Système Centralisé

L'objectif de ce projet est de construire de zéro l'infrastructure informatique complète d'une école (ou d'une entreprise), en faisant cohabiter les mondes **Windows** et **Linux**, tout en sécurisant les accès.

---

## 📖 Le concept (expliqué simplement)

Imaginez une grande école très sécurisée. Ce laboratoire reproduit exactement ce fonctionnement :
* **Le Serveur Windows (La Direction) :** C'est lui qui possède le grand carnet d'adresses de l'école. Il connaît tous les élèves, les professeurs, et gère qui a le droit d'aller dans quelle salle.
* **Le Serveur Linux Debian (La Salle de classe) :** C'est l'ordinateur sur lequel les élèves viennent travailler. Il doit demander l'autorisation à la Direction pour laisser entrer quelqu'un.
* **Le Pare-feu OPNsense (Le Vigile) :** Il surveille la porte d'entrée de l'école. Quand quelqu'un veut entrer (depuis Internet ou le réseau), le vigile appelle la Direction pour vérifier son identité avant d'ouvrir.

---

## 🖥️ L'Architecture du Laboratoire (Les 3 Machines)

Voici les 3 machines virtuelles (VMs) qui composent mon réseau local :

| Machine | Rôle dans le réseau | Adresse IP | Système d'exploitation |
| :--- | :--- | :--- | :--- |
| **srv-simplon** | Contrôleur de Domaine (AD), DNS, NPS | `10.0.10.10` | Windows Server |
| **OPNsense** | Routeur, Pare-feu, Client RADIUS | `10.0.10.254` | FreeBSD (OPNsense) |
| **debian-srv** | Machine cliente/serveur de fichiers liés | `10.0.10.20` | Linux Debian 12 |

---

## 🛠️ Ce qui a été mis en place (État actuel)

Le laboratoire est pleinement fonctionnel et intègre les technologies suivantes :

### 1. L'Annuaire Centralisé (Active Directory / AD DS)
Le cœur du réseau s'appelle `simplon.local`. Tous les utilisateurs sont créés ici.
* **Pourquoi ?** Pour que les utilisateurs n'aient qu'un seul identifiant et un seul mot de passe pour accéder à tout le réseau.
* **Méthode utilisée :** L'approche **AGDLP**. C'est une norme professionnelle de sécurité.
  * On crée des "Badges" (Groupes Globaux) : `G_Apprenants` et `G_Formateurs`.
  * On crée des "Serrures" (Groupes Domaine Locaux) : `DL_Dossier_Cours`.
  * On place les utilisateurs dans les badges, et les badges dans les serrures.

### 2. Le Partage de Fichiers avec accès restreint (SMB)
Un dossier `cours` est stocké sur le serveur Windows.
* Seuls les membres de la serrure `DL_Dossier_Cours` peuvent y accéder.
* **Interopérabilité :** Ce dossier est "monté" (accroché) directement dans la machine Linux (dans `/mnt/cours`). Les apprenants qui se connectent sur Linux voient les fichiers de Windows !

### 3. L'intégration de Linux au domaine Windows (realmd / sssd)
La machine Debian ne vit pas dans son coin. Elle a été intégrée au domaine Windows.
* **Piège évité :** Par défaut, Linux ne comprend pas Windows. J'ai installé des "traducteurs" (`realmd` et `sssd`) pour qu'ils se comprennent.
* **Sécurité :** Une règle a été ajoutée pour que **seul le groupe `G_Apprenants`** ait le droit d'ouvrir une session sur cette machine Linux. Le formateur est bloqué.

### 4. L'Authentification Réseau Centralisée (NPS / RADIUS)
Le pare-feu OPNsense est configuré pour ne pas gérer les mots de passe lui-même. 
* **Comment ça marche ?** Si quelqu'un veut s'authentifier sur le pare-feu, OPNsense (le client RADIUS) contacte secrètement le service NPS de Windows Server. 
* **Pourquoi ?** Cela permet de centraliser à 100 % la sécurité. Si on supprime un compte dans l'Active Directory, son accès réseau au pare-feu est coupé à la seconde même.

---

## ⚙️ Automatisation (PowerShell)

Toutes les étapes réalisées graphiquement (GUI) ont été traduites en scripts **PowerShell** pour pouvoir redéployer le laboratoire rapidement en cas de crash, ou pour l'installer chez un vrai client de manière professionnelle. 

*(Les scripts de création de groupes, de partages et de rôles NPS sont disponibles dans les dossiers de ce dépôt).*