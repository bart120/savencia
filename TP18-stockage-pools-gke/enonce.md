# TP18 – Stockage persistant et pools de nœuds

## Objectifs

- Comprendre les **StorageClass**, **PersistentVolumeClaim** et **PersistentVolume**
- Vérifier que des données survivent à la disparition d'un pod
- Ajouter un **pool de nœuds** et y déplacer des pods
- Vider un nœud avant maintenance (`cordon`, `drain`)
- Repérer les réglages de **mise à jour** du cluster

## Prérequis

- TP17 terminé : l'espace de noms `app` existe, `hello` et `hello-yaml` tournent

> Les libellés de la console sont indiqués en anglais.

## Consignes

### Volume persistant

1. Listez les classes de stockage du cluster :

   ```bash
   kubectl get storageclass
   ```

2. Appliquez le manifeste fourni : une demande de volume `data` de 1 Gio et un pod `writer`
   qui y écrit l'heure toutes les 10 secondes.

   ```bash
   kubectl apply -f ~/savencia/TP18-stockage-pools-gke/stockage.yaml
   kubectl get pvc,pv -n app
   ```

3. Dans **Compute Engine > Disks**, retrouvez le disque créé pour ce volume.
   Dans **Kubernetes Engine > Storage**, retrouvez la demande `data`.

4. Lisez le fichier, supprimez le pod, attendez son remplacement, puis relisez :

   ```bash
   kubectl exec -n app deploy/writer -- tail -3 /data/journal.txt
   kubectl delete pod -n app -l app=writer
   kubectl rollout status deployment/writer -n app
   kubectl exec -n app deploy/writer -- head -3 /data/journal.txt
   ```

### Pool de nœuds

5. Dans la page du cluster `gke-std`, onglet **Nodes**, ajoutez un pool de nœuds :

   | Paramètre | Valeur |
   |---|---|
   | Name | `pool-2` |
   | Number of nodes | **1** |
   | Machine type | `e2-standard-2` |
   | Boot disk | Balanced persistent disk, **30 Go** |
   | Kubernetes label | `pool` = `pool-2` |

6. Une fois le nœud prêt :

   ```bash
   kubectl get nodes -L cloud.google.com/gke-nodepool,pool
   ```

### Maintenance d'un nœud

7. Dans un second onglet, surveillez les pods : `kubectl get pods -n app -o wide --watch`.
   Repérez le nœud qui porte le pod `writer`, puis videz-le :

   ```bash
   NODE=$(kubectl get pod -n app -l app=writer -o jsonpath='{.items[0].spec.nodeName}')
   kubectl cordon $NODE
   kubectl drain $NODE --ignore-daemonsets --delete-emptydir-data
   ```

8. Vérifiez que `writer` a redémarré ailleurs **avec ses données**, puis remettez le nœud en
   service :

   ```bash
   kubectl exec -n app deploy/writer -- head -3 /data/journal.txt
   kubectl uncordon $NODE
   ```

### Mises à jour

9. Dans l'onglet **Details** du cluster, repérez : le canal de publication, la version des
   nœuds, la **fenêtre de maintenance** (**Automation > Maintenance window**). Dans le
   détail de `pool-2`, repérez la **stratégie de mise à jour** (*surge upgrade*).
   Ne lancez pas de mise à jour.

## Questions

1. Quel est le rôle de la **StorageClass** ? Qui a créé le PersistentVolume et le disque ?
2. Pourquoi le volume est-il resté **Pending** jusqu'au démarrage du pod ?
3. Pourquoi le pod `writer` utilise-t-il la stratégie `Recreate` ?
4. Que se passe-t-il pour le disque si l'on supprime le PVC ? Et si l'on supprime le
   cluster sans supprimer le PVC ?
5. À quoi sert un second pool de nœuds en production ?
6. Comment GKE met-il à jour les nœuds sans interrompre les applications ? Quel objet
   Kubernetes permet de limiter le nombre de pods arrêtés en même temps ?
