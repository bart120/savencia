# TP05 – Modèle d'instance

## Objectifs

- Créer un modèle d'instance (instance template) à partir d'une image personnalisée
- Comprendre pourquoi un modèle n'est pas modifiable et comment le versionner

## Prérequis

- TP04 terminé : l'image `img-nginx` est à l'état **Prêt**

## Consignes

1. Dans **Compute Engine > Modèles d'instance**, créez un modèle :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `tpl-nginx-v1` |
   | Emplacement | Régional, `europe-west1` |
   | Série / type de machine | E2 / `e2-small` |
   | Disque de démarrage | Images personnalisées > votre projet > `img-nginx`, 10 Go, équilibré |
   | Compte de service | Compte de service Compute Engine par défaut |
   | Pare-feu | Autoriser le trafic HTTP |
   | Interface réseau | `default`, **IPv4 externe : Éphémère** |
   | Libellés | `env` = `formation`, `app` = `nginx` |
   | Script de démarrage | aucun |

2. Avant de valider, consultez le **Code équivalent**.
3. Créez le modèle, puis vérifiez sa fiche : image, étiquette réseau, IP externe.
4. Essayez de modifier le modèle : quelles options la console propose-t-elle ?

## Questions

1. Combien coûte un modèle d'instance ?
2. Pourquoi nommer le modèle avec un suffixe `-v1` ?
3. Quelle étiquette réseau la case « Autoriser le trafic HTTP » ajoute-t-elle ? À quoi va-t-elle servir ?
4. Image personnalisée ou script de démarrage : avantages et inconvénients de chaque approche ?
5. Modèle régional ou global : quelle différence ?
