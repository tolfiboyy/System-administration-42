*This activity has been created as part of the 42 curriculum by tolfiboyy.*

# Born2beRoot

## Description

Born2beRoot est un projet d’administration système dont l’objectif est de créer et de sécuriser un premier serveur dans une machine virtuelle.

La machine a été créée avec **VirtualBox** et utilise **Debian**, sans interface graphique. Le projet met notamment en pratique :

- la virtualisation ;
- l’installation d’un système minimal ;
- le partitionnement chiffré avec LUKS et LVM ;
- la gestion des utilisateurs et des groupes ;
- la configuration d’une politique de mots de passe ;
- la sécurisation de `sudo` ;
- la configuration d’un serveur SSH ;
- la mise en place d’un pare-feu UFW ;
- l’utilisation d’AppArmor ;
- l’automatisation d’un script de surveillance avec cron.

## Choix du système d’exploitation

### Pourquoi Debian ?

J’ai choisi **Debian** car cette distribution est stable, légère et très bien documentée. Elle est adaptée à un premier projet d’administration système et permet d’installer uniquement les composants nécessaires.

### Avantages de Debian

- grande stabilité ;
- documentation abondante ;
- gestion simple des paquets avec APT ;
- faible consommation de ressources ;
- adaptée aux serveurs ;
- AppArmor disponible et intégré.

### Inconvénients de Debian

- certains logiciels sont proposés dans des versions moins récentes ;
- la configuration se fait principalement en ligne de commande ;
- certaines opérations demandent une bonne compréhension des fichiers de configuration.

## Principaux choix techniques

### Virtualisation

La machine virtuelle est exécutée avec **VirtualBox**. Aucun environnement graphique n’a été installé dans la VM.

### Partitionnement et chiffrement

Le disque utilise :

1. une partition de démarrage ;
2. un conteneur chiffré avec **LUKS** ;
3. des volumes logiques gérés avec **LVM**.

LUKS protège les données lorsque le disque est arrêté ou verrouillé. LVM permet d’organiser le stockage en volumes logiques plus faciles à gérer.

Les volumes sont séparés afin d’isoler les différentes parties du système, notamment la racine, les données des utilisateurs, les fichiers temporaires, les journaux et la mémoire d’échange.

### Utilisateurs et groupes

Le système contient :

- le compte `root` ;
- un utilisateur principal nommé `tolfiboyy` ;
- un groupe `user42` ;
- le groupe `sudo`.

L’utilisateur principal appartient aux groupes `user42` et `sudo`. L’accès aux privilèges administrateur se fait ponctuellement avec `sudo`, plutôt qu’en travaillant directement avec le compte `root`.

### Politique de mots de passe

La politique mise en place impose notamment :

- une expiration du mot de passe après 30 jours ;
- un délai minimal de 2 jours avant un nouveau changement ;
- un avertissement 7 jours avant expiration ;
- au moins 10 caractères ;
- une majuscule, une minuscule et un chiffre ;
- au maximum 3 caractères identiques consécutifs ;
- l’interdiction d’inclure le nom de l’utilisateur ;
- une différence suffisante avec l’ancien mot de passe.

La durée de vie des mots de passe est configurée avec `/etc/login.defs` et `chage`. Leur complexité est contrôlée avec PAM et `libpam-pwquality`.

### Sudo

La configuration de `sudo` applique plusieurs règles de sécurité :

- trois tentatives maximum en cas de mauvais mot de passe ;
- un message d’erreur personnalisé ;
- l’enregistrement des entrées et sorties ;
- des journaux stockés dans `/var/log/sudo/` ;
- l’utilisation obligatoire d’un TTY ;
- un `secure_path` limité aux chemins autorisés.

### SSH

Le service **OpenSSH** permet l’administration distante de la machine.

Configuration principale :

- SSH écoute sur le port `4242` ;
- la connexion directe avec l’utilisateur `root` est interdite ;
- la connexion s’effectue avec un utilisateur normal.

Exemple depuis la machine hôte :

```bash
ssh tolfiboyy@127.0.0.1 -p 4242
```

Une redirection de port VirtualBox transmet la connexion du port `4242` de la machine hôte vers le port `4242` de la VM.

### Pare-feu UFW

**UFW** filtre les connexions réseau. Le pare-feu est activé au démarrage et seul le port `4242` est ouvert pour SSH.

### AppArmor

**AppArmor** limite les actions que certains programmes peuvent effectuer grâce à des profils de sécurité. Il est activé au démarrage du système.

### Monitoring

Le script `/usr/local/bin/monitoring.sh` affiche périodiquement des informations sur la machine :

- architecture du système ;
- nombre de processeurs physiques et virtuels ;
- utilisation de la mémoire ;
- utilisation du disque ;
- charge du processeur ;
- date du dernier démarrage ;
- utilisation de LVM ;
- connexions TCP établies ;
- utilisateurs connectés ;
- adresses IP et MAC ;
- nombre de commandes exécutées avec `sudo`.

Le résultat est envoyé à tous les terminaux connectés avec `wall`. Le script est lancé automatiquement par `cron` au démarrage puis toutes les dix minutes.

## Comparaisons demandées

### Debian et Rocky Linux

| Debian | Rocky Linux |
|---|---|
| Basée sur l’écosystème Debian | Compatible avec l’écosystème Red Hat Enterprise Linux |
| Utilise APT et les paquets `.deb` | Utilise DNF et les paquets `.rpm` |
| AppArmor est généralement utilisé | SELinux est généralement utilisé |
| Très accessible pour débuter | Souvent utilisée dans des environnements professionnels proches de RHEL |
| Stable et largement documentée | Stable et orientée serveur d’entreprise |

Debian a été retenue pour sa simplicité, sa stabilité et sa documentation.

### AppArmor et SELinux

| AppArmor | SELinux |
|---|---|
| Utilisé notamment sur Debian et Ubuntu | Utilisé notamment sur Rocky Linux, Fedora et RHEL |
| Règles principalement fondées sur les chemins des fichiers | Règles fondées sur des labels et des contextes de sécurité |
| Configuration souvent plus simple à lire | Contrôle très fin, mais configuration plus complexe |
| Profils en mode `enforce` ou `complain` | Modes `enforcing`, `permissive` ou `disabled` |

Les deux systèmes appliquent un contrôle d’accès obligatoire afin de limiter les dégâts qu’un programme compromis pourrait provoquer.

### UFW et firewalld

| UFW | firewalld |
|---|---|
| Interface simplifiée pour gérer le pare-feu | Gestion dynamique du pare-feu |
| Couramment utilisé sur Debian et Ubuntu | Couramment utilisé sur Rocky Linux et Fedora |
| Commandes simples, adaptées aux débutants | Utilise notamment des zones et des services |
| Exemple : `ufw allow 4242` | Exemple : `firewall-cmd --add-port=4242/tcp` |

Dans ce projet, UFW est utilisé car la machine fonctionne sous Debian.

### VirtualBox et UTM

| VirtualBox | UTM |
|---|---|
| Disponible sur plusieurs systèmes d’exploitation | Principalement utilisé sur macOS |
| Virtualisation classique sur les machines compatibles | Basé notamment sur QEMU et les technologies Apple |
| Interface complète pour gérer les VM | Très adapté aux Mac Apple Silicon |
| Utilisé pour ce projet | Alternative autorisée lorsque VirtualBox n’est pas utilisable |

## Instructions

### Prérequis

- VirtualBox ;
- le disque virtuel du projet ;
- une configuration de redirection du port TCP `4242`.

### Démarrage

1. Ouvrir VirtualBox.
2. Sélectionner la machine Born2beRoot.
3. Vérifier qu’aucun snapshot n’est présent avant l’évaluation.
4. Démarrer la machine.
5. Déverrouiller le disque chiffré avec la phrase secrète LUKS.
6. Se connecter avec l’utilisateur principal.

### Connexion SSH

Depuis la machine hôte :

```bash
ssh tolfiboyy@127.0.0.1 -p 4242
```

### Commandes de vérification

#### Système

```bash
uname -a
hostname
systemctl get-default
```

#### Utilisateurs et groupes

```bash
id tolfiboyy
getent group sudo
getent group user42
```

#### SSH

```bash
sudo systemctl status ssh
sudo ss -ltnp | grep 4242
```

#### Pare-feu

```bash
sudo ufw status verbose
```

#### AppArmor

```bash
sudo systemctl status apparmor
sudo aa-status
```

#### Disques, chiffrement et LVM

```bash
lsblk
lsblk -f
sudo pvs
sudo vgs
sudo lvs
df -h
```

#### Politique de mots de passe

```bash
sudo chage -l tolfiboyy
sudo chage -l root
```

#### Sudo

```bash
sudo visudo -c
sudo less /var/log/sudo/sudo.log
```

#### Monitoring et cron

```bash
sudo /usr/local/bin/monitoring.sh
sudo crontab -l
sudo systemctl status cron
```

Pour arrêter temporairement l’exécution automatique :

```bash
sudo systemctl stop cron
```

Pour la relancer :

```bash
sudo systemctl start cron
```

## Structure du dépôt

```text
.
├── README.md
└── signature.txt
```

Le disque virtuel lui-même ne doit pas être envoyé dans le dépôt.

## Signature

La signature SHA-1 du disque virtuel doit être enregistrée dans `signature.txt`.

La VM doit être éteinte avant de calculer la signature :

```bash
sha1sum "/chemin/vers/le/disque/born2beroot.vdi"
```

Toute modification du disque virtuel peut changer cette signature.

## Ressources

- manuel Debian ;
- documentation de VirtualBox ;
- pages de manuel accessibles avec `man` ;
- documentation OpenSSH ;
- documentation UFW ;
- documentation AppArmor ;
- documentation LVM ;
- documentation cryptsetup/LUKS ;
- documentation PAM ;
- documentation sudo ;
- documentation systemd ;
- documentation cron.

Exemples de pages de manuel utiles :

```bash
man ssh
man sshd_config
man sudo
man sudoers
man ufw
man systemctl
man crontab
man chage
man lsblk
man lvm
man cryptsetup
```

## Utilisation de l’intelligence artificielle

Une intelligence artificielle a été utilisée comme outil pédagogique pour :

- reformuler certaines notions d’administration système ;
- préparer des questions de soutenance ;
- expliquer des commandes et leurs options ;
- organiser les informations du projet ;
- aider à structurer et relire ce README.

La configuration de la machine, les commandes et le contenu de ce document doivent être vérifiés directement sur la VM.
