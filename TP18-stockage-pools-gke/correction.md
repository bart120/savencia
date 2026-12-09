# TP18 – Correction

## Console et commandes

1. `kubectl get storageclass` affiche notamment :

   | Classe | Disque | Remarque |
   |---|---|---|
   | `standard-rwo` | Balanced persistent disk | **Par défaut** |
   | `premium-rwo` | SSD persistent disk | Plus performant, plus cher |
   | `standard` | Standard persistent disk (HDD) | Ancienne classe |

   Toutes utilisent le pilote CSI `pd.csi.storage.gke.io` et le mode
   `WaitForFirstConsumer`.
2. Juste après `apply`, le PVC est `Pending`. Dès que le pod `writer` est planifié sur un
   nœud, le PVC passe `Bound`, et un PV `pvc-xxxx` de 1 Gio apparaît.
3. **Compute Engine > Disks** : un disque `pvc-xxxx`, 1 Go, Balanced, dans la zone
   `europe-west1-b`, **In use by** le nœud qui porte le pod.
   **Kubernetes Engine > Storage** : onglet **Persistent volume claims**, `data`, Bound.
4. Après la suppression du pod, les premières lignes du fichier sont toujours là : le
   disque a été détaché puis rattaché au nouveau pod.
5. Page du cluster > onglet **Nodes** > **Add node pool** :
   - **Node pool details** : Name `pool-2`, Number of nodes `1`
   - **Nodes** : Machine type `e2-standard-2`, Boot disk type **Balanced persistent disk**,
     size `30`
   - **Metadata** > **Kubernetes labels** > **Add Kubernetes label** : `pool` = `pool-2`
   - **Create** (2 à 3 minutes)

   Équivalent :

   ```bash
   gcloud container node-pools create pool-2 --cluster=gke-std --zone=europe-west1-b \
     --num-nodes=1 --machine-type=e2-standard-2 --disk-type=pd-balanced --disk-size=30 \
     --node-labels=pool=pool-2
   ```
6. Trois nœuds : deux dans `default-pool`, un dans `pool-2` avec l'étiquette `pool=pool-2`.
7. `cordon` marque le nœud `SchedulingDisabled`. `drain` expulse ses pods (sauf les
   DaemonSets) : les Deployments les recréent sur les autres nœuds.
8. `writer` redémarre sur un autre nœud, le disque y est rattaché, le fichier contient
   toujours les anciennes lignes. `uncordon` rend le nœud à nouveau disponible ; les pods
   déjà déplacés n'y reviennent pas d'eux-mêmes.
9. **Details** : Release channel **Regular**, Node version identique au plan de contrôle
   ou un peu en retard ; **Maintenance window** : aucune par défaut (les mises à jour
   peuvent alors avoir lieu à tout moment). Détail du pool : **Surge upgrade**, Max surge
   `1`, Max unavailable `0`.

## Réponses aux questions

1. **StorageClass.** Elle décrit *comment* créer un volume : pilote, type de disque,
   politique de récupération, mode de liaison. Le pilote CSI a créé le disque Compute Engine
   et le PV **à la demande** du PVC : c'est le provisionnement dynamique.
2. **Pending.** Mode `WaitForFirstConsumer` : un disque persistant est **zonal**, et ne
   peut s'attacher qu'à une VM de sa zone. Le pilote attend de savoir sur quel nœud tourne
   le pod pour créer le disque dans la bonne zone.
3. **Recreate.** Le volume est `ReadWriteOnce` : un seul nœud à la fois. Avec
   `RollingUpdate`, le nouveau pod pourrait démarrer sur un autre nœud et rester bloqué en
   attendant le disque, tenu par l'ancien pod.
4. **Suppression.** Politique `Delete` (par défaut des classes dynamiques) : supprimer le
   PVC supprime le PV **et le disque**. Si l'on supprime le cluster sans supprimer les PVC,
   les disques restent dans **Compute Engine > Disks**, orphelins et facturés. D'où la règle :
   supprimer les espaces de noms avant le cluster.
5. **Second pool.** Séparer des charges aux besoins différents : machines à forte mémoire,
   GPU, VM Spot pour les traitements interruptibles, nœuds dédiés à une équipe ou à des
   données sensibles (étiquettes, *taints* et *tolerations*). Un pool peut aussi être
   remplacé (nouveau type de machine) sans toucher aux autres.
6. **Mises à jour des nœuds.** Par vagues : GKE crée un nœud de surplus à la nouvelle
   version (*surge*), vide un ancien nœud (`cordon` + `drain`), puis le supprime. Il
   existe aussi la mise à jour *blue-green* (un pool complet en parallèle). Un
   **PodDisruptionBudget** fixe le nombre minimal de pods disponibles pendant ces
   évictions. Les fenêtres et exclusions de maintenance choisissent le moment.

## Terraform

`main.tf` reprend le TP16 et ajoute :

| Ressource | Objet GCP |
|---|---|
| `google_container_node_pool.pool2` | Pool `pool-2`, 1 nœud, étiquette `pool=pool-2`, surge upgrade 1/0 |

```bash
cp ~/savencia/TP18-stockage-pools-gke/main.tf ~/tf-gke/
cd ~/tf-gke
terraform plan  -var="project_id=inow-gcpform-sXX"   # 1 to add
terraform apply -var="project_id=inow-gcpform-sXX"
```

Les volumes, eux, sont des objets Kubernetes : ils sont décrits dans `stockage.yaml`.
