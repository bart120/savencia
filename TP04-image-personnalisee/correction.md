# TP04 – Correction

## Console

1. **Compute Engine > Instances de VM** > menu ⋮ de `vm-tp1` > **Arrêter**.
2. **Compute Engine > Images > Créer une image** :
   - Nom `img-nginx`
   - Source **Disque**, disque source `vm-tp1`
   - Emplacement **Régional**, `europe-west1`
   - Famille `nginx-formation`
   - Libellé `env` = `formation`
   - **Créer** (1 à 2 minutes).
3. L'image passe à l'état **Prêt** (coche verte).
4. Fiche de `img-nginx` > **Créer une instance** : nom `vm-test-image`, zone `europe-west1-b`,
   cocher **Autoriser le trafic HTTP**, pas de script de démarrage > **Créer**.
   La page web s'affiche sur son IP externe sans aucune installation.
5. Menu ⋮ de `vm-test-image` > **Supprimer**.

Équivalent `gcloud` :

```bash
gcloud compute instances stop vm-tp1 --zone=europe-west1-b
gcloud compute images create img-nginx \
  --source-disk=vm-tp1 --source-disk-zone=europe-west1-b \
  --family=nginx-formation --storage-location=europe-west1 \
  --labels=env=formation
```

## Réponses aux questions

1. **Arrêter la VM.** Pour que le disque soit dans un état **cohérent** (aucune écriture en
   cours). La création sur VM démarrée est possible (option `--force`) mais déconseillée.
2. **Famille.** Une famille pointe toujours vers la **dernière image non obsolète** qu'elle
   contient. Les modèles qui référencent la famille prennent automatiquement la nouvelle
   version lors de la création de nouvelles VM.
3. **Contenu d'une image.** Le contenu d'**un seul disque** (OS, logiciels, fichiers).
   Elle ne contient ni le type de machine, ni le réseau, ni les métadonnées, ni les
   disques additionnels.
4. **Comparaison.**

   | | Image | Image de machine | Instantané |
   |---|---|---|---|
   | Contenu | 1 disque | Toute la VM : tous les disques + configuration | 1 disque |
   | Usage | Créer des VM en série, modèles d'instance | Cloner ou sauvegarder une VM complète | Sauvegarder un disque |
   | Utilisable dans un modèle d'instance | Oui | Non | Non (convertir d'abord en image) |
   | Planifiable | Non | Non | Oui |

5. **« Bonjour depuis vm-tp1 ».** Le fichier `index.html` a été écrit une fois, sur le disque
   de `vm-tp1`, par le script de démarrage. L'image copie ce fichier tel quel ; aucun script
   ne le réécrit sur la nouvelle VM.

## Terraform

`main.tf` reprend le TP03 et ajoute :

| Changement | Rôle |
|---|---|
| `desired_status = "TERMINATED"` sur la VM | Terraform arrête `vm-tp1-tf` |
| `google_compute_image.img` (`img-nginx-tf`, famille `nginx-formation-tf`) | Image créée à partir du disque de démarrage de la VM |

L'image référence `google_compute_instance.vm.boot_disk[0].source` : Terraform attend donc
la fin de la mise à jour de la VM (arrêt) avant de créer l'image.

```bash
cp ~/savencia/TP04-image-personnalisee/main.tf ~/tf-tp/
cd ~/tf-tp
terraform plan  -var="project_id=inow-gcpform-sXX"   # 1 to add, 1 to change
terraform apply -var="project_id=inow-gcpform-sXX"
```
