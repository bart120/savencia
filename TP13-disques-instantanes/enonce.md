# TP13 – Disques persistants et instantanés

## Objectifs

- Ajouter un disque de données à une VM, le formater et le monter
- Agrandir un disque à chaud
- Prendre un instantané (snapshot) et planifier des instantanés
- Restaurer des données à partir d'un instantané

## Prérequis

- TP10 terminé : la VM `vm-prive` existe

## Consignes

1. Dans **Compute Engine > Disques**, créez un disque :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `disk-data` |
   | Emplacement | Zonal, `europe-west1-b` |
   | Type | Disque persistant équilibré |
   | Taille | 10 Go |
   | Programmation d'instantanés | Aucune pour l'instant |

2. Rattachez-le à `vm-prive` (page de la VM > **Modifier** > **Ajouter un disque existant**),
   avec le nom d'appareil `data`.

3. En SSH sur `vm-prive`, formatez et montez le disque :

   ```bash
   lsblk
   sudo mkfs.ext4 -m 0 -F /dev/disk/by-id/google-data
   sudo mkdir -p /mnt/data
   sudo mount -o discard,defaults /dev/disk/by-id/google-data /mnt/data
   echo "fichier important" | sudo tee /mnt/data/important.txt
   df -h /mnt/data
   ```

4. **Agrandissement.** Passez `disk-data` à **20 Go** dans la console, sans arrêter la VM,
   puis dans la VM :

   ```bash
   sudo resize2fs /dev/disk/by-id/google-data
   df -h /mnt/data
   ```

5. **Instantané manuel.** Créez l'instantané `snap-data` du disque `disk-data`, emplacement
   **Régional** `europe-west1`.

6. **Planification.** Dans **Compute Engine > Instantanés > Programmations d'instantanés**,
   créez `snap-quotidien` : région `europe-west1`, tous les jours à 02:00, conservation
   7 jours. Rattachez-la à `disk-data`.

7. **Restauration.** Supprimez le fichier dans la VM (`sudo rm /mnt/data/important.txt`).
   Créez un disque `disk-restaure` à partir de `snap-data`, rattachez-le à `vm-prive`
   (nom d'appareil `restaure`), montez-le en lecture seule et récupérez le fichier :

   ```bash
   sudo mkdir -p /mnt/restaure
   sudo mount -o ro /dev/disk/by-id/google-restaure /mnt/restaure
   sudo cp /mnt/restaure/important.txt /mnt/data/
   ```

## Questions

1. Un disque persistant est-il attaché physiquement à la VM ? Peut-il survivre à sa VM ?
2. Quels types de disques existe-t-il, et lequel choisir par défaut ?
3. Peut-on réduire la taille d'un disque ?
4. Les instantanés sont-ils complets ou incrémentiels ? Que se passe-t-il si on supprime
   le premier ?
5. Instantané, image, image de machine : à quoi sert chacun ?
6. Comment protéger un disque contre la perte d'une **zone** entière ?
7. Quand utiliser Filestore ou NetApp Volumes plutôt qu'un disque persistant ?
