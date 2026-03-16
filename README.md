**Configuration complète RBAC dans Jenkins avec OpenLDAP**

Ce guide explique comment mettre en place le contrôle d’accès basé sur les rôles (RBAC) dans Jenkins en utilisant OpenLDAP.
Il couvre la configuration d’OpenLDAP, la création d’utilisateurs et de groupes, ainsi que l’intégration avec Jenkins pour l’authentification et l’autorisation.

**Phase 1 : Configuration OpenLDAP avec utilisateurs et groupes**

Qu’est-ce qu’OpenLDAP ?

OpenLDAP est une implémentation open-source du protocole LDAP (Lightweight Directory Access Protocol).
Il permet de stocker et gérer centralement les utilisateurs, groupes et droits d’accès.
C’est comme une base de données pour la gestion des identités, que Jenkins peut utiliser pour l’authentification et l’autorisation

**Étape 1 : Installer OpenLDAP sur EC2**

</> bash

sudo apt-get update
sudo apt-get install slapd ldap-utils -y

**Étape 2 : Configurer OpenLDAP**

sudo dpkg-reconfigure slapd

| Invite                                        | Explication                                | Valeur               |
| --------------------------------------------- | ------------------------------------------ | -------------------- |
| Omettre la configuration d’OpenLDAP ?         | Configurer le serveur manuellement         | Non                  |
| Nom de domaine DNS                            | Définit la base DN LDAP                    | adildal.com      |
| Nom de l’organisation                         | Libellé pour l’organisation                | adildal         |
| Mot de passe administrateur                   | Mot de passe pour l’admin LDAP             | (votre mot de passe) |
| Backend de base de données                    | Backend recommandé                         | MDB                  |
| Supprimer la base lors de la purge de slapd ? | Évite la suppression accidentelle          | Non                  |
| Déplacer l’ancienne base ?                    | Si configurations existantes, les déplacer | Oui                  |

**Étape 3 : Structure DIT**
Qu’est-ce que le DIT ?

Le DIT est la structure hiérarchique de la base LDAP.
On peut le voir comme un système de fichiers pour les données d’identité.
Base DN : dc=devopsshack,dc=com

Crée le Fichier : base.ldif

dn: ou=users,dc=adildal,dc=com
objectClass: organizationalUnit
ou: users

dn: ou=groups,dc=adildal,dc=com
objectClass: organizationalUnit
ou: groups

**Ajouter la structure de base :**

ldapadd -x -D "cn=admin,dc=adildal,dc=com" -W -f base.ldif

**Étape 4 : Créer des utilisateurs**
Fichier : users.ldif

dn: uid=adminuser,ou=users,dc=adildal,dc=com
objectClass: inetOrgPerson
uid: adminuser
sn: Admin
cn: Admin User
userPassword: adminpass

dn: uid=devuser1,ou=users,dc=adildal,dc=com
objectClass: inetOrgPerson
uid: devuser1
sn: Developer1
cn: Dev User1
userPassword: devpass1

dn: uid=devuser2,ou=users,dc=adildal,dc=com
objectClass: inetOrgPerson
uid: devuser2
sn: Developer2
cn: Dev User2
userPassword: devpass2

dn: uid=viewer1,ou=users,dc=adildal,dc=com
objectClass: inetOrgPerson
uid: viewer1
sn: Viewer1
cn: Viewer User1
userPassword: viewerpass1

**Ajouter les utilisateurs :**

ldapadd -x -D "cn=admin,dc=adildal,dc=com" -W -f users.ldif

**Étape 5 : Créer des groupes**
Fichier : groups.ldif

dn: cn=jenkins-admins,ou=groups,dc=adildal,dc=com
objectClass: groupOfNames
cn: jenkins-admins
member: uid=adminuser,ou=users,dc=adildal,dc=com

dn: cn=jenkins-devs,ou=groups,dc=adildal,dc=com
objectClass: groupOfNames
cn: jenkins-devs
member: uid=devuser1,ou=users,dc=adildal,dc=com
member: uid=devuser2,ou=users,dc=adildal,dc=com

dn: cn=jenkins-viewers,ou=groups,dc=adildal,dc=com
objectClass: groupOfNames
cn: jenkins-viewers
member: uid=viewer1,ou=users,dc=adildal,dc=com

**Ajouter les groupes :**

ldapadd -x -D "cn=admin,dc=adildal,dc=com" -W -f groups.ldif

**Étape 6 : Vérifier l’annuaire LDAP**

ldapsearch -x -b "dc=adildal,dc=com"

**Phase 2 : RBAC Jenkins avec OpenLDAP**

**Étape 1 : Installer le plugin LDAP**

Aller dans : Gérer Jenkins → Gérer les plugins → Disponible
Rechercher : LDAP Plugin
Installer et redémarrer Jenkins.

**Étape 2 : Configurer l’authentification LDAP**

Aller dans : Gérer Jenkins → Configurer la sécurité globale
Dans Security, sélectionner LDAP

Champs de connexion LDAP :

Server	// ldap://3.110.123.68:389	// Adresse et port du serveur LDAP
Root DN //	dc=adildal,dc=com	// Base DN pour les recherches
User Search Base //	ou=users	// Où se trouvent les utilisateurs
User Search Filter // (uid={0})	// Filtre de connexion
Group Search Base //	ou=groups	 // Où se trouvent les groupes
Group Membership Filter //	(member={0})	 // Recherche les membres d’un groupe
Manager DN //	cn=admin,dc=devopsshack,dc=com	// Compte admin pour les requêtes

Tester la connexion avec adminuser/adminpass.

**Étape 3 : Configurer l’autorisation Jenkins (RBAC)**

Matrix-based Security (recommandé)

Dans Authorization, sélectionner Matrix-based security

Ajouter les groupes LDAP avec le préfixe @ :

Identité	Permissions

@jenkins-admins	Toutes les permissions
@jenkins-devs	Lecture et Build des jobs
@jenkins-viewers	Lecture des jobs

Le préfixe @ indique à Jenkins qu’il s’agit d’un groupe LDAP.

**Test sur Jenkins**
Il n'y a plus qu'a relancer jenkins, et se connecter avec les profils crées.
Les permissions fonctionnent :) 

**Passons au Script de sauvegarde Jenkins**

Ce script permet de sauvegarder le contenu de jenkins y compris les configurations, jobs,plugins et utilisateurs.
Il crée un répertoire daté pour chaque sauvegarde et peut également générer une archive compressée.


#!/bin/bash

Date du jour
DATE=$(date +%F)

Répertoire de sauvegarde
BACKUP_DIR="/home/ubuntu/backup/jenkins-$DATE"



Arrêter Jenkins avant la sauvegarde
sudo systemctl stop jenkins

Créer le répertoire de sauvegarde et copier le contenu de Jenkins Home
mkdir -p $BACKUP_DIR
cp -r /var/lib/jenkins/* $BACKUP_DIR

**Redémarrer Jenkins après la sauvegarde**
sudo systemctl start jenkins

**Optionnel : créer une archive compressée et supprimer le répertoire temporaire**
tar -czf /home/ubuntu/backup/jenkins-$DATE.tar.gz -C /home/ubuntu/backup jenkins-$DATE
rm -rf $BACKUP_DIR

echo "✅ Sauvegarde Jenkins terminée : /home/ubuntu/backup/jenkins-$DATE.tar.gz"

Conseil : Tu peux ajouter ce script dans un cron job pour automatiser les sauvegardes, par exemple tous les jours à minuit :

0 0 * * * /home/ubuntu/jenkins-backup.sh


