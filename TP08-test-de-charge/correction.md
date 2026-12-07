# TP08 – Correction

## Console

### Montée en charge

1. **Groupes d'instances > `mig-nginx`** > onglet **Surveillance**.
2. **Instances de VM** > **SSH** sur la VM `mig-nginx-xxxx` :

   ```bash
   sudo apt-get install -y stress-ng
   stress-ng --cpu 0 --timeout 600     # 0 = tous les vCPU
   ```

3. Le CPU dépasse 60 %. Après **1 à 3 minutes**, une 2ᵉ VM apparaît, puis une 3ᵉ,
   réparties sur d'autres zones (forme de distribution équilibrée). Le groupe ne dépasse
   jamais 3 VM (maximum).

### Réduction

4. Après Ctrl+C, le CPU retombe immédiatement, mais le groupe ne revient à 1 VM qu'après
   **une dizaine de minutes** : c'est la **période de stabilisation** de l'autoscaler.

### Auto-réparation

5. Après `sudo systemctl stop nginx`, la vérification d'état échoue : la VM passe à
   **Défaillante** au bout d'environ 30 s (3 échecs × 10 s), puis elle est **recréée**
   (même nom, nouveau disque issu de l'image).
6. Une VM supprimée à la main est **recréée** par le groupe en moins d'une minute.

### Nettoyage

7. **Groupes d'instances** > `mig-nginx` > **Supprimer** (ses VM sont supprimées avec lui).
8. **Instances de VM** > `vm-tp1` > **Supprimer** ;
   **Réseau VPC > Adresses IP** > `ip-vm-tp1` > **Libérer l'adresse statique**.
9. Terraform :

   ```bash
   cd ~/tf-tp
   terraform destroy -var="project_id=inow-gcpform-sXX"
   ```

10. **Instances de VM** : la liste doit être vide.

Équivalent `gcloud` du nettoyage :

```bash
gcloud compute instance-groups managed delete mig-nginx --region=europe-west1 --quiet
gcloud compute instances delete vm-tp1 --zone=europe-west1-b --quiet
gcloud compute addresses delete ip-vm-tp1 --region=europe-west1 --quiet
gcloud compute instances list
```

## Réponses aux questions

1. **Réduction lente.** Pour éviter l'effet « yo-yo » : supprimer des VM au moindre creux
   de charge, puis les recréer au pic suivant, dégrade le service. L'autoscaler attend une
   baisse durable (environ 10 minutes) avant de réduire. Les **contrôles de réduction**
   permettent de rendre la réduction encore plus progressive.
2. **VM supprimée qui revient.** Le groupe maintient en permanence la **taille cible**
   calculée par l'autoscaler. Une VM manquante est recréée.
3. **VM en marche recréée.** La vérification d'état teste l'**application** (réponse HTTP sur
   le port 80), pas la VM. nginx arrêté = application en panne = VM remplacée.
4. **Supprimer durablement une VM d'un groupe.** Réduire le minimum (ou la taille) du groupe,
   ou utiliser **Supprimer les instances** depuis la page du groupe, qui réduit la taille
   cible en même temps. Ou supprimer le groupe entier.
5. **Coût des ressources conservées.** Le modèle d'instance et la vérification d'état sont
   **gratuits**. L'image est facturée au stockage (quelques centimes par mois pour 10 Go).
   Elles peuvent être conservées pour les TP suivants.

## Terraform

`main.tf` reprend le TP07 et ajoute :

| Changement | Rôle |
|---|---|
| `scale_in_control` dans l'autoscaler | Au plus 1 VM supprimée par fenêtre de 5 minutes |
| Sortie `commande_instances` | Commande pour lister les VM du groupe pendant le test |

```bash
cp ~/savencia/TP08-test-de-charge/main.tf ~/tf-tp/
cd ~/tf-tp
terraform apply -var="project_id=inow-gcpform-sXX"   # 1 to change
```

Nettoyage :

```bash
terraform destroy -var="project_id=inow-gcpform-sXX"
```
