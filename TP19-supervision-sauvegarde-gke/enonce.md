# TP19 – Superviser et sauvegarder GKE

## Objectifs

- Lire les métriques et les journaux d'un cluster et de ses applications
- Sauvegarder un espace de noms avec **Backup for GKE**, volumes compris
- Simuler une perte de données et restaurer l'espace de noms

## Prérequis

- TP18 terminé : l'espace de noms `app` contient `hello`, `hello-yaml` et `writer` avec
  son volume `data`
- Backup for GKE activé sur `gke-std` (TP16)

> Les libellés de la console sont indiqués en anglais.

## Consignes

### Supervision

1. Dans la page du cluster `gke-std`, ouvrez l'onglet **Observability**. Repérez
   l'utilisation CPU et mémoire du cluster, par nœud et par espace de noms.

2. Dans **Kubernetes Engine > Workloads > hello**, ouvrez les onglets **Observability**
   et **Logs**.

3. Dans **Logging > Logs Explorer**, affichez les journaux des conteneurs de l'espace
   de noms `app` :

   ```
   resource.type="k8s_container"
   resource.labels.cluster_name="gke-std"
   resource.labels.namespace_name="app"
   ```

   Puis seulement ceux du pod `writer` (ajoutez un filtre sur
   `resource.labels.container_name`).

4. Dans **Monitoring > Dashboards**, ouvrez le tableau de bord **GKE**, filtrez sur
   `gke-std`, et repérez les redémarrages de conteneurs.

### Sauvegarde

5. Notez la dernière ligne du journal de `writer` :

   ```bash
   kubectl exec -n app deploy/writer -- tail -1 /data/journal.txt
   ```

6. Dans **Kubernetes Engine > Backup for GKE**, créez un plan de sauvegarde :

   | Paramètre | Valeur |
   |---|---|
   | Name | `bp-app` |
   | Cluster | `gke-std` |
   | Location | `europe-west1` |
   | Périmètre | **Selected namespaces** : `app` |
   | Données des volumes | **Incluses** |
   | Secrets | Inclus |
   | Planification | Aucune |
   | Rétention | 7 jours |

7. Depuis le plan `bp-app`, lancez une sauvegarde manuelle `sauvegarde-1`. Attendez l'état
   **Succeeded**.

### Incident et restauration

8. Simulez une erreur grave :

   ```bash
   kubectl delete namespace app
   kubectl get all -n app
   ```

   Vérifiez dans **Compute Engine > Disks** que le disque du volume a disparu.

9. Créez un plan de restauration :

   | Paramètre | Valeur |
   |---|---|
   | Name | `rp-app` |
   | Backup plan | `bp-app` |
   | Cluster cible | `gke-std` |
   | Espaces de noms | **Selected namespaces** : `app` |
   | Conflits | **Delete and restore** |
   | Données des volumes | **Restaurées depuis la sauvegarde** |

10. Restaurez `sauvegarde-1` avec le plan `rp-app` (restauration `restauration-1`).
    Une fois l'état **Succeeded**, vérifiez :

    ```bash
    kubectl get all,pvc -n app
    kubectl exec -n app deploy/writer -- head -3 /data/journal.txt
    kubectl get service hello-service -n app
    ```

## Questions

1. Quels agents collectent les métriques et les journaux du cluster ? Faut-il les
   installer ?
2. Que contient une sauvegarde Backup for GKE ? Où sont stockées les données des volumes ?
3. Le journal de `writer` contient-il les lignes écrites entre la sauvegarde et la
   suppression ? Pourquoi ?
4. L'adresse IP de `hello-service` est-elle la même qu'avant ? Quelle conséquence, et
   comment l'éviter ?
5. Pourquoi une sauvegarde de cluster reste-t-elle utile quand tous les manifestes sont
   dans Git ?
6. Comment protéger les sauvegardes contre une suppression accidentelle ou malveillante ?
