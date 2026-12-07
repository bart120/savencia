# TP03 – Correction

## Console

1. IP externe : colonne **IP externe** de la liste des VM.
2. **Arrêter** : menu ⋮ de la ligne > **Arrêter**. L'état passe à « Arrêtée ».
   Le disque et la configuration restent ; l'IP externe éphémère disparaît.
3. **Changer le type de machine** : fiche de la VM > **Modifier** > Type de machine `e2-medium`
   > **Enregistrer**. VM démarrée, le champ est grisé : le changement exige une VM arrêtée.
4. **Démarrer** : menu ⋮ > **Démarrer/Reprendre**. L'IP externe est **différente** : une IP
   éphémère est rendue à Google à l'arrêt.
5. **IP statique** : **Réseau VPC > Adresses IP**, ligne de l'IP de `vm-tp1` > menu ⋮ >
   **Promouvoir en adresse IP statique**, nom `ip-vm-tp1`.
6. Après arrêt et redémarrage, l'IP **ne change plus**.
7. **Agrandir le disque** : **Compute Engine > Disques** > `vm-tp1` > **Modifier** > 20 Go.
   L'opération se fait à chaud. Sur Debian, la partition et le système de fichiers sont
   agrandis automatiquement au prochain démarrage ; sinon :

   ```bash
   sudo growpart /dev/sda 1
   sudo resize2fs /dev/sda1
   df -h /
   ```

8. **Suspendre** / **Reprendre** : menu ⋮. **Réinitialiser** : menu ⋮ > **Réinitialiser**.

Équivalents `gcloud` :

```bash
gcloud compute instances stop   vm-tp1 --zone=europe-west1-b
gcloud compute instances set-machine-type vm-tp1 --zone=europe-west1-b --machine-type=e2-medium
gcloud compute instances start  vm-tp1 --zone=europe-west1-b
gcloud compute disks resize     vm-tp1 --zone=europe-west1-b --size=20GB
gcloud compute instances suspend vm-tp1 --zone=europe-west1-b
gcloud compute instances resume  vm-tp1 --zone=europe-west1-b
gcloud compute instances reset   vm-tp1 --zone=europe-west1-b
```

## Réponses aux questions

1. **VM arrêtée.** On ne paie plus le CPU ni la mémoire, mais on paie toujours les
   **disques**, les **IP statiques** réservées et les éventuelles licences au disque.
2. **Type de machine.** Changer de type revient à changer de matériel virtuel (CPU, mémoire) :
   la VM doit être replacée sur un hôte adapté, ce qui impose un arrêt.
3. **Réduire un disque.** Impossible. Il faut créer un disque plus petit, y copier les données,
   puis remplacer l'ancien. D'où l'intérêt de partir petit et d'agrandir au besoin.
4. **Arrêter / Suspendre / Réinitialiser.**

   | Action | Effet | Mémoire conservée | Facturation |
   |---|---|---|---|
   | Arrêter | Arrêt propre de l'OS | Non | Disques uniquement |
   | Suspendre | Mise en veille (comme un portable fermé) | Oui | Disques + stockage de la mémoire |
   | Réinitialiser | Redémarrage brutal (coupure de courant) | Non | Inchangée |

5. **IP statique.** Non : une IP statique **réservée mais non attachée** à une ressource en
   marche est facturée. C'est une ressource à surveiller lors du nettoyage.

## Terraform

`main.tf` reprend le TP02 et modifie la VM :

| Changement | Effet dans `terraform plan` |
|---|---|
| `machine_type = "e2-medium"` | `~ update in-place` |
| `allow_stopping_for_update = true` | Autorise Terraform à arrêter la VM pour appliquer le changement |
| Nouvelle ressource `google_compute_address.ip_vm` (`ip-vm-tf`) | `+ create` |
| `access_config { nat_ip = ... }` | La VM utilise l'IP statique |

Sans `allow_stopping_for_update`, `terraform apply` échoue : Terraform refuse d'arrêter
une VM sans autorisation explicite.

Lisez toujours le plan avant d'appliquer : `~` = modification sur place,
`-/+` = destruction puis recréation (perte des données du disque de démarrage).

```bash
cp ~/savencia/TP03-cycle-de-vie-vm/main.tf ~/tf-tp/
cd ~/tf-tp
terraform plan  -var="project_id=inow-gcpform-sXX"   # 1 to add, 1 to change
terraform apply -var="project_id=inow-gcpform-sXX"
```
