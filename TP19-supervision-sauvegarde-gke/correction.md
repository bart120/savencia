# TP19 – Correction

## Console

1. Onglet **Observability** du cluster : graphiques CPU, mémoire, disque, réseau, avec un
   sélecteur par nœud, par espace de noms ou par charge de travail. Les données viennent
   de **Cloud Monitoring**, aucune installation n'est nécessaire.
2. **Workloads > hello** : l'onglet **Observability** montre les métriques des pods, l'onglet
   **Logs** leurs journaux (une ligne par requête HTTP reçue par `hello-app`).
3. **Logs Explorer** : coller la requête, **Run query**. Pour `writer` :

   ```
   resource.type="k8s_container"
   resource.labels.cluster_name="gke-std"
   resource.labels.namespace_name="app"
   resource.labels.container_name="writer"
   ```

   `writer` n'écrit que dans son fichier : il n'a presque aucun journal. Seul ce qu'un
   conteneur écrit sur sa **sortie standard** est collecté.
4. **Monitoring > Dashboards > GKE** : vues **Clusters**, **Nodes**, **Workloads**,
   **Containers**, avec le nombre de redémarrages (*restarts*) par conteneur.
5. Exemple : `Tue Dec 8 10:42:10 UTC 2026 writer-7c9f...`.
6. **Kubernetes Engine > Backup for GKE** > onglet **Backup plans** > **Create a backup
   plan** :
   - **Plan details** : Name `bp-app`, Cluster `gke-std`, Location `europe-west1`
   - **Backup scope** : **Selected namespaces**, `app` ; cocher **Include persistent volume
     data** et **Include secrets** ; Encryption **Google-managed**
   - **Schedule and retention** : pas de planification ; Backup retain days `7`
   - **Create**
7. Plan `bp-app` > **Start a backup** : Name `sauvegarde-1` > **Start**. Onglet
   **Backups** : état **In progress**, puis **Succeeded** en 2 à 4 minutes.
8. `kubectl delete namespace app` supprime tout son contenu : pods, services (et donc
   l'équilibreur de `hello-service`), PVC (et donc le disque, politique `Delete`).
9. Onglet **Restore plans** > **Create a restore plan** :
   - Name `rp-app`, Backup plan `bp-app`, Cluster `gke-std`
   - **Namespaces to restore** : **Selected namespaces**, `app`
   - **Namespaced resource restore mode** : **Delete and restore**
   - **Volume data restore policy** : **Restore volume data from backup**
   - **Cluster-scoped resources** : aucune
   - **Create**
10. Onglet **Backups** > `sauvegarde-1` > **Restore** : Restore plan `rp-app`, Name
    `restauration-1` > **Restore**. Après 3 à 5 minutes : les trois déploiements, les
    services, le PVC `data` (nouveau disque créé à partir de l'instantané) et le
    journal de `writer` sont de retour.

Équivalent `gcloud` :

```bash
gcloud beta container backup-restore backup-plans create bp-app \
  --location=europe-west1 \
  --cluster=projects/$(gcloud config get project)/locations/europe-west1-b/clusters/gke-std \
  --selected-namespaces=app --include-volume-data --include-secrets \
  --backup-retain-days=7
gcloud beta container backup-restore backups create sauvegarde-1 \
  --backup-plan=bp-app --location=europe-west1 --wait-for-completion
```

## Réponses aux questions

1. **Agents.** `fluentbit-gke` (journaux) et `gke-metrics-agent` (métriques) tournent en
   DaemonSet dans `kube-system`, installés et mis à jour par GKE. On choisit seulement ce
   qui est collecté (composants système, charges de travail, Managed Prometheus) dans
   **Details > Features**.
2. **Contenu.** Les **objets Kubernetes** des espaces de noms choisis (manifestes,
   configuration, secrets si demandé) et, en option, les **données des volumes**, sous
   forme d'**instantanés de disques persistants**. Le tout est stocké et géré par le
   service, dans la région du plan de sauvegarde, et facturé au Go.
3. **Lignes perdues.** Non : la restauration ramène l'état **au moment de la sauvegarde**.
   Les écritures postérieures sont perdues. C'est le **RPO** : il dépend de la fréquence de
   sauvegarde, d'où l'intérêt d'une planification (par exemple toutes les heures).
4. **Adresse IP.** Une nouvelle adresse externe est attribuée : l'ancienne était éphémère
   et a été libérée avec le service. Les clients ou le DNS qui la connaissaient ne
   fonctionnent plus. Pour l'éviter : réserver une **adresse statique** et l'indiquer dans
   le service (`spec.loadBalancerIP`, ou l'annotation dédiée selon la version), ou exposer
   l'application derrière un **Ingress / Gateway** avec une IP statique et un nom DNS.
5. **Git ne suffit pas.** Git contient l'état *voulu* des applications, pas les **données**
   des volumes, ni les objets créés à la main ou par des opérateurs. La sauvegarde sert aussi
   à cloner un environnement ou à migrer vers un autre cluster (restauration sur un cluster
   cible différent).
6. **Protection.** Verrou de suppression (*backup delete lock days*), rétention minimale,
   droits IAM séparés (seule une équipe d'exploitation peut supprimer des sauvegardes),
   plan de sauvegarde dans une autre région, et pour les cas critiques un projet dédié aux
   sauvegardes.

## Terraform

`main.tf` reprend le TP18 et ajoute :

| Ressource | Objet GCP |
|---|---|
| `google_gke_backup_backup_plan.app` | Plan `bp-app-tf` : espace de noms `app`, volumes et secrets inclus, rétention 7 jours, sauvegarde quotidienne à 3 h |
| `google_gke_backup_restore_plan.app` | Plan `rp-app-tf` : restauration de `app` en mode *Delete and restore*, volumes restaurés |

```bash
cp ~/savencia/TP19-supervision-sauvegarde-gke/main.tf ~/tf-gke/
cd ~/tf-gke
terraform plan  -var="project_id=inow-gcpform-sXX"   # 2 to add
terraform apply -var="project_id=inow-gcpform-sXX"
```

Terraform crée les **plans** ; les sauvegardes elles-mêmes sont produites par la
planification ou lancées à la demande.
