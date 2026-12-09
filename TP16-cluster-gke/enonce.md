# TP16 – Créer un cluster GKE Standard

## Objectifs

- Créer un cluster GKE **Standard** zonal dans la console
- Se connecter au cluster avec `kubectl` depuis Cloud Shell
- Identifier ce que Google gère (plan de contrôle) et ce que vous gérez (nœuds)
- Comparer les modes **Standard** et **Autopilot**

## Prérequis

- Les VM et groupes d'instances des TP précédents sont supprimés : le cluster a besoin
  de vos quotas de vCPU et d'adresses IP

> Les libellés de la console sont indiqués en anglais.

## Consignes

1. Dans **Kubernetes Engine > Clusters**, cliquez sur **Create**. Le formulaire proposé
   crée un cluster Autopilot : passez en mode **Standard**.

2. Créez le cluster `gke-std` :

   | Paramètre | Valeur |
   |---|---|
   | Name | `gke-std` |
   | Location type | **Zonal**, `europe-west1-b` |
   | Release channel | **Regular** |
   | Pool `default-pool` : nombre de nœuds | **2** |
   | Pool `default-pool` : type de machine | `e2-standard-2` |
   | Pool `default-pool` : disque de démarrage | **Balanced persistent disk**, **30 Go** |
   | Réseau / sous-réseau | `default` / `default` |
   | Fonctionnalité **Backup for GKE** | **Activée** (utilisée au TP19) |

   La création prend 5 à 8 minutes. Pendant ce temps, ouvrez l'onglet **Details** du
   cluster et repérez : la version du plan de contrôle, le canal de publication,
   le point de terminaison (endpoint), la plage d'adresses des pods.

3. Dans **Compute Engine > VM instances**, repérez les VM qui portent les nœuds.

4. Dans Cloud Shell, connectez-vous au cluster :

   ```bash
   gcloud container clusters get-credentials gke-std --zone=europe-west1-b
   kubectl get nodes -o wide
   kubectl get namespaces
   kubectl get pods -n kube-system
   ```

5. Affichez les informations d'un nœud :

   ```bash
   kubectl describe node $(kubectl get nodes -o name | head -1)
   ```

   Repérez la zone, le type de machine, la capacité et la part **allocatable**.

## Questions

1. Qui gère le plan de contrôle ? Le voyez-vous dans la liste des VM ?
2. Pourquoi les nœuds apparaissent-ils dans Compute Engine ? Que se passe-t-il si vous
   supprimez l'une de ces VM ?
3. Quelle différence entre un cluster **zonal** et un cluster **régional** ? Lequel choisir
   en production ?
4. À quoi sert le **canal de publication** ?
5. Pourquoi la capacité *allocatable* d'un nœud est-elle inférieure à sa capacité ?
6. Quelles sont les différences entre **Standard** et **Autopilot** (gestion des nœuds,
   facturation, contraintes) ? Lequel choisiriez-vous pour une nouvelle application ?
