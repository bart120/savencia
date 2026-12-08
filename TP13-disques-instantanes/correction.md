# TP13 – Correction

## Console

1. **Compute Engine > Disques > Créer un disque** : `disk-data`, zone `europe-west1-b`,
   source **Disque vide**, type **Disque persistant équilibré**, 10 Go,
   programmation d'instantanés **Aucune**. **Créer**.
2. Page de `vm-prive` > **Modifier** > **Disques supplémentaires** > **Associer un disque
   existant** : `disk-data`, mode lecture/écriture, **Nom de l'appareil** : personnalisé
   `data` > **Enregistrer** > **Enregistrer**. La VM n'est pas arrêtée.
3. `lsblk` montre un nouveau périphérique `sdb` de 10 Go, sans partition. Le lien
   `/dev/disk/by-id/google-data` reprend le nom d'appareil choisi à l'étape 2.
   Pour un montage permanent, ajouter une ligne dans `/etc/fstab` (avec l'option `nofail`).
4. Page du disque > **Modifier** > taille `20` > **Enregistrer**. `resize2fs` étend le
   système de fichiers à chaud : `df` affiche 20 Go.
5. Page du disque > **Créer un instantané** : `snap-data`, emplacement **Régional**
   `europe-west1` > **Créer**. (Par défaut, l'emplacement est **multirégional** `eu`.)
6. **Instantanés > Programmations d'instantanés > Créer** : `snap-quotidien`, région
   `europe-west1`, fréquence **Tous les jours**, heure 02:00, conservation **7 jours** >
   **Créer**. Puis page du disque > **Modifier** > Programmation `snap-quotidien`.
7. **Disques > Créer un disque** : `disk-restaure`, même zone, source **Instantané**
   `snap-data`. Rattachement comme à l'étape 2. Le disque restauré porte déjà un système de
   fichiers : **ne pas le reformater**.

Équivalent `gcloud` :

```bash
gcloud compute disks create disk-data --zone=europe-west1-b --type=pd-balanced --size=10GB
gcloud compute instances attach-disk vm-prive --zone=europe-west1-b \
  --disk=disk-data --device-name=data
gcloud compute disks resize disk-data --zone=europe-west1-b --size=20GB
gcloud compute snapshots create snap-data \
  --source-disk=disk-data --source-disk-zone=europe-west1-b --storage-location=europe-west1
gcloud compute resource-policies create snapshot-schedule snap-quotidien \
  --region=europe-west1 --daily-schedule --start-time=02:00 --max-retention-days=7
gcloud compute disks add-resource-policies disk-data \
  --zone=europe-west1-b --resource-policies=snap-quotidien
gcloud compute disks create disk-restaure --zone=europe-west1-b --source-snapshot=snap-data
```

## Réponses aux questions

1. **Disque réseau.** Un disque persistant est un **stockage en réseau** : il peut être
   détaché, rattaché à une autre VM, et survivre à la suppression de sa VM (option
   « Conserver le disque »).
2. **Types de disques.**

   | Type | Usage |
   |---|---|
   | Standard (`pd-standard`) | HDD : gros volumes séquentiels peu coûteux |
   | Équilibré (`pd-balanced`) | SSD : **choix par défaut**, bon rapport prix/performance |
   | SSD (`pd-ssd`) | Bases de données exigeantes |
   | Extrême, Hyperdisk | Performances provisionnées, indépendantes de la taille |
   | SSD local | Très rapide, mais **éphémère** (perdu à l'arrêt de la VM) |

3. **Réduction.** Impossible : un disque ne peut qu'être agrandi. Pour réduire, créer un
   disque plus petit et y copier les données.
4. **Incrémentiels.** Le premier instantané est complet ; les suivants ne stockent que les
   blocs modifiés. On peut supprimer n'importe lequel : Google reporte les blocs encore
   nécessaires sur l'instantané suivant. Chaque instantané reste restaurable seul.
5. **Comparatif.**

   | Objet | Contenu | Usage |
   |---|---|---|
   | Instantané | Un disque | Sauvegarde, restauration, copie entre zones |
   | Image | Un disque de démarrage | Modèle pour créer des VM (TP04) |
   | Image de machine | Tous les disques + configuration de la VM | Cloner ou sauvegarder une VM entière |

6. **Perte d'une zone.** Un **disque persistant régional** réplique les écritures de façon
   synchrone dans deux zones de la région. Les instantanés, stockés au niveau régional ou
   multirégional, permettent aussi de recréer le disque dans une autre zone.
7. **Partage de fichiers.** Un disque persistant n'est accessible en écriture que par **une
   seule VM** (sauf mode multi-écriture spécifique). Pour un partage **NFS** entre
   plusieurs VM ou pods GKE : **Filestore**. Pour du **SMB** (Windows), des fonctions
   avancées (clones, réplication) ou une migration depuis NetApp sur site :
   **NetApp Volumes**.

## Terraform

`main.tf` reprend le TP12 et ajoute :

| Ressource | Objet GCP |
|---|---|
| `google_compute_disk.data` | Disque `disk-data-tf` |
| `google_compute_attached_disk.data` | Rattachement à `vm-prive-tf`, nom d'appareil `data` |
| `google_compute_resource_policy.snap_quotidien` | Programmation `snap-quotidien-tf` |
| `google_compute_disk_resource_policy_attachment.data` | Programmation appliquée au disque |
| `google_compute_snapshot.data` | Instantané `snap-data-tf` |
| `google_compute_disk.restaure` | Disque `disk-restaure-tf` créé depuis l'instantané |

Terraform ne formate pas et ne monte pas les disques : cela reste une opération dans le
système (ou dans un script de démarrage). L'instantané créé ici est donc celui d'un disque
vide. Le bloc `lifecycle { ignore_changes = [attached_disk] }`, présent sur `vm-prive-tf`
depuis le TP10, évite que Terraform détache le disque rattaché par une ressource séparée.

```bash
cp ~/savencia/TP13-disques-instantanes/main.tf ~/tf-infra/
cd ~/tf-infra
terraform plan  -var="project_id=inow-gcpform-sXX"   # 6 to add
terraform apply -var="project_id=inow-gcpform-sXX"
```
