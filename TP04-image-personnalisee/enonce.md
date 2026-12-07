# TP04 – Image personnalisée

## Objectifs

- Créer une image personnalisée à partir du disque d'une VM
- Utiliser une famille d'images
- Créer une VM à partir de cette image
- Distinguer image, image de machine et instantané

## Prérequis

- `vm-tp1` existe et nginx y est installé (page « Bonjour » visible)

## Consignes

1. **Arrêtez** `vm-tp1`.
2. Dans **Compute Engine > Images**, créez une image :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `img-nginx` |
   | Source | Disque : le disque de démarrage de `vm-tp1` |
   | Emplacement | Régional, `europe-west1` |
   | Famille | `nginx-formation` |
   | Libellé | `env` = `formation` |

3. Attendez que l'image soit à l'état **Prêt**.
4. Depuis la fiche de l'image, créez une VM `vm-test-image` (trafic HTTP autorisé,
   **sans script de démarrage**). Vérifiez que la page web s'affiche sur son IP externe.
5. Supprimez `vm-test-image`.

## Questions

1. Pourquoi arrêter la VM avant de créer l'image ?
2. À quoi sert une **famille** d'images ?
3. Que contient une image ? Que ne contient-elle pas ?
4. Quelle différence avec une **image de machine** ? Avec un **instantané** ?
5. Pourquoi `vm-test-image` affiche-t-elle « Bonjour depuis vm-tp1 » et non son propre nom ?
