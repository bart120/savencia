# TP07 – Groupe d'instances géré et autoscaling

## Objectifs

- Créer un groupe d'instances géré (MIG) régional à partir d'un modèle
- Configurer l'autoscaling sur l'utilisation du processeur
- Configurer l'auto-réparation avec une vérification d'état

## Prérequis

| Élément | Attendu |
|---|---|
| Image | `img-nginx` à l'état **Ready** |
| Modèle d'instance | `tpl-nginx-v1` (image `img-nginx`, étiquette `http-server`, IP externe éphémère) |
| Vérification d'état | `hc-http` |
| Règle de pare-feu | `allow-health-check` |
| `vm-tp1` | arrêtée |

> Les libellés de la console sont indiqués en anglais.

## Consignes

1. Dans **Compute Engine > Instance groups**, cliquez sur **Create instance group**,
   puis choisissez **New managed instance group (stateless)** :

   | Champ | Valeur |
   |---|---|
   | Name | `mig-nginx` |
   | Instance template | `tpl-nginx-v1` |
   | Location | Multiple zones, région `europe-west1`, zones b, c et d |
   | Target distribution shape | Balanced |
   | Autoscaling mode | On: add and remove instances to the group |
   | Minimum / Maximum number of instances | 1 / 3 |
   | Autoscaling signals | CPU utilization, cible 60 % |
   | Initialization period | 60 s |
   | Autohealing | Health check `hc-http`, Initial delay 120 s |
   | Port mapping | `http` → 80 |

2. Parcourez sans les activer : **Scale-in controls**, **Schedules**,
   **Predictive autoscaling** et la politique de mise à jour (**Updates**).
3. Cliquez sur **Create**.
4. Vérifiez :
   - qu'une VM `mig-nginx-xxxx` apparaît et dans quelle zone ;
   - que son état de santé passe à **Healthy** ;
   - que la page web s'affiche sur son IP externe ;
   - l'onglet **Monitoring** du groupe.

## Questions

1. Différence entre groupe **géré**, géré **avec état** (stateful) et **non géré** (unmanaged) ?
2. MIG **zonal** ou **régional** : lequel choisir en production, et pourquoi ?
3. Que représentent le minimum et le maximum d'instances en termes de coût ?
4. À quoi sert la **période d'initialisation** ?
5. Quelle différence entre **autoscaling** et **auto-réparation** (autohealing) ?
6. Comment changer le type de machine des VM du groupe ?
