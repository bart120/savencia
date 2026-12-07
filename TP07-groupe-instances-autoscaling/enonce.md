# TP07 – Groupe d'instances géré et autoscaling

## Objectifs

- Créer un groupe d'instances géré (MIG) régional à partir d'un modèle
- Configurer l'autoscaling sur l'utilisation du processeur
- Configurer l'auto-réparation avec une vérification d'état

## Prérequis

| Élément | Attendu |
|---|---|
| Image | `img-nginx` à l'état « Prêt » |
| Modèle d'instance | `tpl-nginx-v1` (image `img-nginx`, étiquette `http-server`, IP externe éphémère) |
| Vérification d'état | `hc-http` |
| Règle de pare-feu | `allow-health-check` |
| `vm-tp1` | arrêtée |

## Consignes

1. Dans **Compute Engine > Groupes d'instances**, créez un **nouveau groupe d'instances géré (sans état)** :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `mig-nginx` |
   | Modèle d'instance | `tpl-nginx-v1` |
   | Emplacement | Plusieurs zones, `europe-west1`, zones b, c et d |
   | Forme de distribution cible | Équilibrée |
   | Mode d'autoscaling | Activé : ajout et suppression d'instances |
   | Nombre minimal / maximal d'instances | 1 / 3 |
   | Signal d'autoscaling | Utilisation du processeur, cible 60 % |
   | Période d'initialisation | 60 s |
   | Auto-réparation | `hc-http`, délai initial 120 s |
   | Mappage de port | `http` → 80 |

2. Parcourez sans les activer : les **contrôles de réduction**, les **planifications**,
   l'**autoscaling prédictif** et la **règle de mise à jour**.
3. Créez le groupe.
4. Vérifiez :
   - qu'une VM `mig-nginx-xxxx` apparaît et dans quelle zone ;
   - que son état de santé passe à **Opérationnelle** ;
   - que la page web s'affiche sur son IP externe ;
   - l'onglet **Surveillance** du groupe.

## Questions

1. Différence entre groupe **géré**, géré **avec état** et **non géré** ?
2. MIG **zonal** ou **régional** : lequel choisir en production, et pourquoi ?
3. Que représentent le minimum et le maximum d'instances en termes de coût ?
4. À quoi sert la **période d'initialisation** ?
5. Quelle différence entre **autoscaling** et **auto-réparation** ?
6. Comment changer le type de machine des VM du groupe ?
