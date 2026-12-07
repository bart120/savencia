# TP01 – Créer une VM dans la console

## Objectifs

- Créer une machine virtuelle Compute Engine depuis la console
- Comprendre les principaux paramètres : zone, type de machine, image, disque, réseau, compte de service
- Faire installer un logiciel au démarrage avec un script de démarrage
- Repérer l'équivalent `gcloud` et Terraform d'une création dans la console

## Prérequis

- Être connecté à la console avec votre compte `stagiaireXX@inow-formation.fr`
- Avoir sélectionné votre projet `inow-gcpform-sXX` en haut de la page

## Consignes

1. Ouvrez **Compute Engine > Instances de VM**. Si la console le demande, activez l'API.
2. Créez une instance avec les caractéristiques suivantes :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `vm-tp1` |
   | Libellé | `env` = `formation` |
   | Région / zone | `europe-west1` / `europe-west1-b` |
   | Série / type de machine | E2 / `e2-small` |
   | Disque de démarrage | Debian 12, disque persistant équilibré, 10 Go |
   | Compte de service | Compte de service Compute Engine par défaut |
   | Pare-feu | Autoriser le trafic HTTP |

3. Dans les options avancées (**Gestion > Automatisation**), ajoutez ce script de démarrage :

   ```bash
   #!/bin/bash
   apt-get update
   apt-get install -y nginx
   echo "Bonjour depuis $(hostname)" > /var/www/html/index.html
   ```

4. **Avant de cliquer sur Créer**, ouvrez **Code équivalent** (en haut à droite du formulaire).
   Repérez la commande `gcloud` et le code Terraform.
5. Créez la VM et attendez qu'elle soit à l'état « En cours d'exécution ».

## Questions

1. Pourquoi faut-il choisir une **zone** et pas seulement une région ?
2. Quel est le coût mensuel estimé affiché à droite du formulaire ? Que se passe-t-il si vous passez en `e2-medium` ?
3. Que fait exactement la case **Autoriser le trafic HTTP** ?
4. Sous quelle identité la VM appelle-t-elle les API Google Cloud ?
5. Quand le script de démarrage s'exécute-t-il, et avec quels droits ?

## Pour aller plus loin

Appliquez la correction Terraform de ce TP (voir le `README.md` à la racine du dépôt) et
comparez la VM `vm-tp1-tf` obtenue avec la vôtre.
