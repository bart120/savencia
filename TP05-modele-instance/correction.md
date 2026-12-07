# TP05 – Correction

## Console

1. **Compute Engine > Modèles d'instance > Créer un modèle d'instance**.
2. Nom `tpl-nginx-v1`, emplacement **Régional**, région `europe-west1`.
3. **Configuration de la machine** : série **E2**, type **`e2-small`**.
4. **Disque de démarrage** > **Modifier** > onglet **Images personnalisées** :
   projet source = votre projet, image `img-nginx`, type **Disque persistant équilibré**,
   10 Go > **Sélectionner**.
5. **Identité et accès aux API** : compte de service Compute Engine par défaut.
6. **Pare-feu** : cocher **Autoriser le trafic HTTP**.
7. **Options avancées > Mise en réseau > Interfaces réseau** > interface `default` :
   **Adresse IPv4 externe : Éphémère** > **OK**.
8. **Options avancées > Gestion** : libellés `env=formation`, `app=nginx` ; script de démarrage vide.
9. **Code équivalent** pour voir la ressource Terraform, puis **Créer**.
10. **Modifier un modèle** : la console ne propose pas de modification. Elle propose
    **Créer un modèle similaire**, qui préremplit un nouveau formulaire.

Équivalent `gcloud` :

```bash
gcloud compute instance-templates create tpl-nginx-v1 \
  --instance-template-region=europe-west1 \
  --machine-type=e2-small \
  --image=img-nginx \
  --boot-disk-size=10GB --boot-disk-type=pd-balanced \
  --tags=http-server \
  --labels=env=formation,app=nginx
```

## Réponses aux questions

1. **Coût.** Rien : un modèle est une simple description. Seules les VM créées à partir de
   lui sont facturées.
2. **Suffixe `-v1`.** Un modèle d'instance est **immuable**. Pour changer quoi que ce soit
   (type de machine, image…), on crée `tpl-nginx-v2`, puis on met à jour le groupe
   d'instances vers ce nouveau modèle (mise à jour progressive).
3. **Étiquette réseau.** `http-server`. Elle est ciblée par la règle `default-allow-http`
   (accès web) et, au TP06, par la règle `allow-health-check` (sondes Google).
4. **Image ou script.**

   | Méthode | Démarrage | Souplesse |
   |---|---|---|
   | Image personnalisée | Rapide : tout est déjà installé | Il faut reconstruire l'image à chaque changement |
   | Image publique + script de démarrage | Plus lent : installation à chaque démarrage | Il suffit de modifier le script |
   | Les deux | Image avec le socle, script pour la configuration finale | Compromis le plus courant |

5. **Régional ou global.** Un modèle **régional** n'est utilisable que dans sa région, et ses
   données y restent. Un modèle **global** est utilisable dans toutes les régions.
   Google recommande les modèles régionaux.

## Terraform

`main.tf` reprend le TP04 et ajoute `google_compute_instance_template.tpl` :

| Attribut | Valeur | Remarque |
|---|---|---|
| `name_prefix` | `tpl-nginx-tf-` | Terraform ajoute un suffixe unique à chaque version |
| `disk.source_image` | `google_compute_image.img.self_link` | Image du TP04 |
| `tags` | `nginx-tf` | Étiquette réseau |
| `lifecycle.create_before_destroy` | `true` | Le nouveau modèle est créé avant la suppression de l'ancien |

`name_prefix` et `create_before_destroy` traduisent l'immuabilité du modèle : toute
modification produit un **nouveau** modèle, et le groupe d'instances qui l'utilise peut
basculer sans interruption.

Ce fichier utilise un modèle **global** (`google_compute_instance_template`) ;
l'équivalent régional est `google_compute_region_instance_template`.

```bash
cp ~/savencia/TP05-modele-instance/main.tf ~/tf-tp/
cd ~/tf-tp
terraform plan  -var="project_id=inow-gcpform-sXX"   # 1 to add
terraform apply -var="project_id=inow-gcpform-sXX"
```
