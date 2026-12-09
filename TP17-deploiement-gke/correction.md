# TP17 – Correction

## Console

1. `kubectl create namespace app` dans Cloud Shell. L'assistant de déploiement ne propose
   que des espaces de noms existants.
2. **Kubernetes Engine > Workloads > Deploy** :
   - **Container** : **Existing container image**, Image path
     `us-docker.pkg.dev/google-samples/containers/gke/hello-app:1.0` > **Done**
   - **Configuration** : Application name `hello`, Namespace `app`, Cluster `gke-std`
   - **Expose** : cocher **Expose deployment as a new service**, Port `80`,
     Target port `8080`, Protocol TCP, Service type **Load balancer**,
     Service name `hello-service`
   - **Deploy**
3. Page du déploiement : 3 pods répartis sur les deux nœuds. Selon la version de la
   console, l'assistant crée aussi un **HorizontalPodAutoscaler** (`hello-hpa`, de 1 à
   5 pods) : il apparaît dans l'onglet **Details**, section **Autoscaler**.
4. Après 1 à 2 minutes, `EXTERNAL-IP` s'affiche. Chaque requête renvoie
   `Hello, world!`, `Version: 1.0.0` et le nom du pod qui a répondu : il change d'une
   requête à l'autre.
5. Le pod supprimé passe en `Terminating`, et un nouveau pod (nouveau nom) est créé
   aussitôt.
6. **Actions > Scale > Edit replicas** : `5` > **Scale**. Si un HPA existe, il ramène le
   nombre de pods dans sa plage, selon la charge : c'est lui qui pilote. Pour fixer le
   nombre à la main, il faut supprimer l'HPA (`kubectl delete hpa -n app hello-hpa`) ou
   modifier ses bornes.
7. Pendant `kubectl set image`, la boucle affiche un mélange de `Version: 1.0.0` et de
   `Version: 2.0.0`, puis seulement `2.0.0`. `rollout history` montre deux révisions.
8. Après `rollout undo`, la boucle repasse à `1.0.0`, et une révision 3 apparaît.
9. `kubectl get deploy,svc,hpa -n app` : `hello-yaml` avec 2/2 pods, un service
   `ClusterIP` sans adresse externe, un HPA `hello-yaml` dont la cible est
   `cpu: x%/50%`.
10. `kubectl apply` compare l'état voulu à l'état réel : seule la différence est
    appliquée (`deployment.apps/hello-yaml configured`, les autres objets `unchanged`).

Test du service interne depuis un pod temporaire :

```bash
kubectl run -n app test --rm -it --image=busybox:1.36 --restart=Never -- wget -qO- http://hello-yaml
```

**Bonus : déclencher l'autoscaler**

```bash
kubectl run -n app charge --image=busybox:1.36 --restart=Never -- \
  /bin/sh -c "while true; do wget -q -O- http://hello-yaml > /dev/null; done"
kubectl get hpa -n app --watch      # le nombre de pods monte apres 1 a 2 minutes
kubectl delete pod -n app charge
```

## Réponses aux questions

1. **Objets Kubernetes.**

   | Objet | Rôle |
   |---|---|
   | Pod | Un ou plusieurs conteneurs qui partagent une IP ; éphémère |
   | Deployment | Maintient N pods identiques ; gère les mises à jour progressives et les retours arrière |
   | Service | Adresse stable (nom DNS + IP) devant un ensemble de pods choisis par étiquette ; `ClusterIP` (interne), `LoadBalancer` (externe) |

2. **Auto-réparation.** Le **ReplicaSet** créé par le Deployment constate qu'il manque un
   pod et en crée un. Le plan de contrôle compare en permanence l'état réel à l'état voulu.
3. **Objet créé.** Un **équilibreur de charge réseau passthrough externe** : une règle de
   transfert avec une IP externe, visible dans **Network services > Load balancing**.
   GKE le crée et le supprime avec le service.
4. **Pas d'erreur.** Le Deployment remplace les pods un par un (`maxSurge`,
   `maxUnavailable`) ; un nouveau pod ne reçoit du trafic qu'une fois prêt, et l'ancien
   n'est retiré qu'ensuite.
5. **Requests.** L'HPA calcule un pourcentage : CPU consommé / CPU **demandé**. Sans
   `requests`, il n'a pas de base de calcul. Les `requests` servent aussi au scheduler
   pour choisir un nœud qui a la place.
6. **Déclaratif.** Le fichier décrit l'état voulu, il est versionné, relu, rejoué à
   l'identique sur un autre cluster (recette, production) et sert de documentation.
   C'est la base du GitOps et des pipelines CI/CD.

## Terraform

Rien de nouveau côté infrastructure : le cluster du TP16 suffit. Les objets Kubernetes
sont décrits dans `app.yaml` et appliqués avec `kubectl`. Terraform sait aussi les gérer
(fournisseur `kubernetes`), mais on sépare en général l'**infrastructure** (Terraform) du
**déploiement des applications** (manifestes, Helm, Cloud Deploy, Argo CD).
