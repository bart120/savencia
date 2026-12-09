# TP16 – Correction

## Console

1. **Kubernetes Engine > Clusters > Create**. En haut du formulaire Autopilot, cliquer sur
   **Switch to Standard cluster** (ou choisir **Standard: You manage your cluster** puis
   **Configure**, selon la version de la console).
2. **Cluster basics** :
   - Name `gke-std`
   - Location type **Zonal**, Zone `europe-west1-b`
   - Control plane version : **Release channel**, **Regular channel**
3. **Node pools > default-pool** :
   - Number of nodes **2**
   - **Nodes** : Machine configuration **General purpose**, série **E2**,
     Machine type `e2-standard-2`
   - Boot disk type **Balanced persistent disk**, Boot disk size **30 GB**
4. **Cluster > Networking** : Network `default`, Node subnet `default` (valeurs par défaut).
5. **Cluster > Features** : cocher **Enable Backup for GKE**.
6. **Create**. Le cluster passe au vert en 5 à 8 minutes.
7. **Compute Engine > VM instances** : deux VM `gke-gke-std-default-pool-xxxx`, créées
   par un groupe d'instances géré propre au pool.

Équivalent `gcloud` :

```bash
gcloud container clusters create gke-std \
  --zone=europe-west1-b \
  --release-channel=regular \
  --num-nodes=2 \
  --machine-type=e2-standard-2 \
  --disk-type=pd-balanced --disk-size=30 \
  --addons=BackupRestore
```

Résultat attendu de `kubectl get nodes -o wide` : deux nœuds `Ready`, avec une IP interne
dans le sous-réseau `default` et une IP externe.

Dans `kube-system`, on trouve les composants gérés par Google qui tournent **sur vos
nœuds** : `kube-proxy`, `kube-dns`, `fluentbit-gke` (journaux), `gke-metrics-agent`
(métriques), `pdcsi-node` (disques persistants), l'agent Backup for GKE.

## Réponses aux questions

1. **Plan de contrôle.** Il est géré par Google (API server, etcd, scheduler, contrôleurs),
   dans un projet Google. Il n'apparaît pas dans vos VM. En Standard, sa gestion est facturée
   0,10 $/h par cluster ; un crédit mensuel couvre un cluster zonal ou Autopilot par compte
   de facturation.
2. **Nœuds.** Ce sont des VM Compute Engine ordinaires, membres d'un groupe d'instances
   géré créé par GKE. Si on en supprime une, le groupe la recrée, et GKE la réintègre au
   cluster. On ne modifie jamais ces VM directement : on agit sur le **pool de nœuds**.
3. **Zonal / régional.**

   | | Zonal | Régional |
   |---|---|---|
   | Plan de contrôle | 1 réplica, dans une zone | 3 réplicas, dans 3 zones |
   | Nœuds | Une zone (ou plusieurs avec des zones de nœuds) | Répliqués dans 3 zones |
   | Mise à jour du plan de contrôle | API indisponible quelques minutes | Sans interruption |
   | Usage | Formation, tests | **Production** |

   Attention : en régional, `--num-nodes=2` donne **2 nœuds par zone**, soit 6 nœuds.
4. **Canal de publication.** Il fixe le rythme des mises à jour automatiques du plan de
   contrôle et des nœuds : **Rapid** (nouveautés), **Regular** (par défaut), **Stable**
   (plus tard, plus éprouvé), **Extended** (support prolongé, payant). Les fenêtres et
   exclusions de maintenance indiquent *quand* les appliquer.
5. **Allocatable.** Une part du CPU et de la mémoire est réservée au système, au kubelet et
   au seuil d'éviction. Les pods ne peuvent demander que la part restante.
6. **Standard / Autopilot.**

   | | Standard | Autopilot |
   |---|---|---|
   | Nœuds | Vous les choisissez et les gérez (pools, types, taille) | Gérés par Google, invisibles |
   | Facturation | Les VM des nœuds, même vides | Les ressources **demandées** par les pods |
   | Sécurité | À configurer | Durcie par défaut (Workload Identity, pas de pods privilégiés) |
   | Contraintes | Aucune | Pas d'accès SSH aux nœuds, certaines charges refusées |
   | Usage | Besoins particuliers (GPU spécifiques, DaemonSets, réglages fins) | **Choix par défaut recommandé par Google** |

## Terraform

`main.tf` crée un cluster équivalent, `gke-std-tf`, avec un pool de nœuds séparé du
cluster (bonne pratique : on peut remplacer le pool sans recréer le cluster).

| Ressource | Objet GCP |
|---|---|
| `google_container_cluster.std` | Cluster zonal `gke-std-tf`, canal Regular, Backup for GKE activé |
| `google_container_node_pool.default` | Pool `default-pool`, 2 nœuds `e2-standard-2`, disque 30 Go |

```bash
mkdir -p ~/tf-gke && cd ~/tf-gke
cp ~/savencia/TP16-cluster-gke/main.tf .
terraform init
terraform plan  -var="project_id=inow-gcpform-sXX"   # 2 to add
terraform apply -var="project_id=inow-gcpform-sXX"
gcloud container clusters get-credentials gke-std-tf --zone=europe-west1-b
```

Le cluster Terraform **double** la consommation de vCPU, de disques et d'adresses IP.
Si `apply` échoue sur un quota, faites seulement le `plan`, ou appliquez puis détruisez
aussitôt avec `terraform destroy`.
