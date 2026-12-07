# TP02 – Correction

## Console

1. **Compute Engine > Instances de VM** > bouton **SSH** sur la ligne de `vm-tp1`.
   Une fenêtre s'ouvre ; la première connexion prend quelques secondes (création de la clé).
2. Dans la session :

   ```bash
   systemctl status nginx      # active (running)
   curl localhost              # Bonjour depuis vm-tp1
   ```

3. L'IP externe est affichée dans la colonne **IP externe** de la liste des VM
   (c'est un lien cliquable), ou sur la fiche de la VM, section **Interfaces réseau**.
   En ligne de commande :

   ```bash
   gcloud compute instances list \
     --format="table(name,zone.basename(),networkInterfaces[0].accessConfigs[0].natIP)"
   ```

4. Sortie du script de démarrage :
   - sur la VM :

     ```bash
     sudo journalctl -u google-startup-scripts.service --no-pager
     ```

   - dans la console : fiche de la VM > **Journalisation**, ou **Logs Explorer** avec la requête :

     ```
     resource.type="gce_instance"
     log_name=~"syslog"
     "startup-script"
     ```

5. Causes fréquentes d'échec du script et correction :

   | Symptôme dans le journal | Cause | Correction |
   |---|---|---|
   | Aucune trace de `startup-script` | Script non renseigné, ou métadonnée mal nommée | La clé doit être exactement `startup-script` |
   | `Exec format error` | Ligne `#!/bin/bash` absente ou précédée d'un espace | Corriger la première ligne |
   | `Could not get lock` / `Temporary failure resolving` | Réseau ou gestionnaire de paquets pas prêt | Relancer le script |

   Relancer le script sans redémarrer :

   ```bash
   sudo google_metadata_script_runner startup
   ```

## Réponses aux questions

1. **Utilisateur.** Un utilisateur Linux portant le nom du compte Google (`stagiaireXX`).
   Il est créé à la volée par l'agent invité Google lors de la première connexion SSH ;
   la console pousse une clé SSH temporaire dans les métadonnées de la VM.
2. **Mot de passe root.** Il n'y en a pas, et l'authentification SSH par mot de passe est
   désactivée. L'utilisateur a les droits `sudo` sans mot de passe :
   `sudo <commande>` ou `sudo -i` pour un shell root.
3. **Droit de connexion.** C'est l'**IAM** qui décide : un `editor` ou `owner` du projet
   peut se connecter et obtient `sudo`. Avec **OS Login**, on affine :
   `roles/compute.osLogin` (sans sudo), `roles/compute.osAdminLogin` (avec sudo).
4. **IP externe.** Colonne **IP externe** de la liste des VM. « Aucune » signifie que
   l'interface réseau n'a pas de configuration d'accès externe : la VM n'est joignable
   qu'en IP privée (accès via équilibreur de charge, IAP ou VPN).
5. **Installation manuelle.** Elle n'est ni reproductible ni traçable : une nouvelle VM
   n'en bénéficie pas. On préfère un script de démarrage, une image personnalisée (TP04)
   ou de l'infrastructure as code.

## Terraform

`main.tf` reprend le TP01 et ajoute des **sorties** (`output`) :

| Sortie | Contenu |
|---|---|
| `vm_ip_externe` | IP externe de `vm-tp1-tf` |
| `vm_url` | URL de la page web |
| `vm_ssh` | Commande `gcloud compute ssh` prête à copier |

```bash
cp ~/savencia/TP02-verification-vm/main.tf ~/tf-tp/
cd ~/tf-tp
terraform apply -var="project_id=inow-gcpform-sXX"   # 0 to add, seules les sorties changent
terraform output vm_url
```
