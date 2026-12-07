# TP07 – Correction

## Console

1. **Compute Engine > Groupes d'instances > Créer un groupe d'instances** >
   **Nouveau groupe d'instances géré (sans état)**.
2. Nom `mig-nginx`, modèle d'instance `tpl-nginx-v1`.
3. **Emplacement** : **Plusieurs zones**, région `europe-west1`, zones `b`, `c`, `d` ;
   forme de distribution cible **Équilibrée**.
4. **Autoscaling** :
   - Mode **Activé : ajout et suppression d'instances au groupe**
   - Minimum **1**, maximum **3**
   - Cliquer sur le signal par défaut : **Utilisation du processeur**, cible **60 %**
   - Période d'initialisation **60 s**
5. **Auto-réparation** : vérification d'état `hc-http`, délai initial **120 s**.
6. **Mappage de port** : **Ajouter un port** > nom `http`, port `80`.
7. **Créer** (1 à 2 minutes).
8. Vérifications :
   - **Groupes d'instances > `mig-nginx`** : une VM `mig-nginx-xxxx` dans l'une des 3 zones ;
   - colonne **État** : **Opérationnelle** après environ 2 minutes ;
   - clic sur son **IP externe** : « Bonjour depuis vm-tp1 » ;
   - onglet **Surveillance** : CPU, nombre d'instances.

Équivalent `gcloud` :

```bash
gcloud compute instance-groups managed create mig-nginx \
  --region=europe-west1 \
  --zones=europe-west1-b,europe-west1-c,europe-west1-d \
  --target-distribution-shape=BALANCED \
  --template=projects/inow-gcpform-sXX/regions/europe-west1/instanceTemplates/tpl-nginx-v1 \
  --size=1 \
  --health-check=hc-http --initial-delay=120

gcloud compute instance-groups managed set-named-ports mig-nginx \
  --region=europe-west1 --named-ports=http:80

gcloud compute instance-groups managed set-autoscaling mig-nginx \
  --region=europe-west1 \
  --min-num-replicas=1 --max-num-replicas=3 \
  --target-cpu-utilization=0.6 --cool-down-period=60
```

### Dépannage

| Symptôme | Cause probable | Correction |
|---|---|---|
| État « Défaillante », VM recréée en boucle | Règle `allow-health-check` absente, ou étiquette `http-server` absente du modèle | Corriger la règle ou créer `tpl-nginx-v2` |
| « Défaillante » alors que la page s'affiche | Mauvais port ou chemin dans `hc-http` | Vérifier HTTP / 80 / `/` |
| Page vide ou 404 | nginx absent de l'image | Recréer l'image depuis une VM où nginx fonctionne |
| Erreur de quota `CPUS` ou `IN_USE_ADDRESSES` | Quota régional atteint | Réduire le maximum ; voir **IAM et administration > Quotas** |
| Pas d'IP externe sur les VM | IPv4 externe « Aucune » dans le modèle | Créer `tpl-nginx-v2` avec une IP éphémère |

## Réponses aux questions

1. **Types de groupes.**
   - **Géré (sans état)** : VM identiques, interchangeables ; autoscaling, auto-réparation,
     mises à jour progressives.
   - **Géré avec état** : chaque VM conserve son nom et ses disques lorsqu'elle est recréée
     (bases de données, applications historiques).
   - **Non géré** : simple regroupement de VM hétérogènes existantes, sans autoscaling ni
     auto-réparation ; sert uniquement de backend à un équilibreur de charge.
2. **Zonal ou régional.** **Régional** en production : les VM sont réparties sur plusieurs
   zones, le service résiste à la perte d'une zone. Le zonal limite la latence entre VM
   mais n'offre aucune tolérance à une panne de zone.
3. **Minimum et maximum.** Le minimum est le socle **payé en permanence**. Le maximum
   plafonne la dépense et protège les quotas.
4. **Période d'initialisation.** Temps nécessaire à une nouvelle VM pour être réellement
   prête. Pendant ce délai, l'autoscaler ignore ses mesures de CPU, faussées par le démarrage.
5. **Autoscaling ou auto-réparation.** L'autoscaling ajuste le **nombre** de VM selon la
   charge. L'auto-réparation **remplace** une VM dont l'application ne répond plus à la
   vérification d'état.
6. **Changer le type de machine.** Créer `tpl-nginx-v2` (**Créer un modèle similaire**),
   puis **Groupes d'instances > `mig-nginx` > Mettre à jour les VM** et choisir le nouveau
   modèle. Le groupe remplace ses VM progressivement.

## Terraform

`main.tf` reprend le TP06 et ajoute :

| Ressource | Objet GCP |
|---|---|
| `google_compute_region_instance_group_manager.mig` | Groupe régional `mig-nginx-tf` |
| `google_compute_region_autoscaler.autoscaler` | Autoscaler `as-nginx-tf` |

Points à remarquer :

- Le groupe ne définit pas de `target_size` : c'est l'autoscaler qui pilote le nombre de VM.
- `update_policy` décrit la mise à jour progressive : jusqu'à 3 VM supplémentaires
  pendant la bascule (`max_surge_fixed`), aucune VM indisponible (`max_unavailable_fixed = 0`).
  Pour un groupe régional, `max_surge_fixed` doit être au moins égal au nombre de zones.
- Modifier le modèle (par exemple `machine_type`) dans `main.tf` crée un nouveau modèle,
  puis le groupe remplace ses VM progressivement : c'est la mise à jour progressive,
  pilotée par le code.

```bash
cp ~/savencia/TP07-groupe-instances-autoscaling/main.tf ~/tf-tp/
cd ~/tf-tp
terraform plan  -var="project_id=inow-gcpform-sXX"   # 2 to add
terraform apply -var="project_id=inow-gcpform-sXX"
```
