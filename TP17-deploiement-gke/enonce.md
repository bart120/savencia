# TP17 – Déployer une application sur GKE

## Objectifs

- Déployer une application conteneurisée depuis la console
- L'exposer sur Internet avec un service de type **LoadBalancer**
- Observer l'auto-réparation, la mise à l'échelle et la mise à jour progressive
- Passer de la console au mode **déclaratif** (manifeste YAML)

## Prérequis

- TP16 terminé : le cluster `gke-std` est prêt et `kubectl` y est connecté

> Les libellés de la console sont indiqués en anglais.

## Consignes

### Déploiement depuis la console

1. Dans Cloud Shell, créez l'espace de noms de l'application :

   ```bash
   kubectl create namespace app
   ```

2. Dans **Kubernetes Engine > Workloads**, cliquez sur **Deploy** :

   | Paramètre | Valeur |
   |---|---|
   | Image de conteneur existante | `us-docker.pkg.dev/google-samples/containers/gke/hello-app:1.0` |
   | Application name | `hello` |
   | Namespace | `app` |
   | Cluster | `gke-std` |
   | Exposition | Service **Load balancer**, port `80`, port cible `8080`, nom `hello-service` |

   Si l'assistant ne propose pas l'exposition, faites-la ensuite depuis la page du
   déploiement : **Actions > Expose**.

3. Ouvrez le déploiement `hello` et repérez : le nombre de pods, les nœuds où ils tournent,
   l'onglet **YAML**. Vérifiez aussi si un **autoscaler** (HPA) a été créé.

4. Attendez l'adresse externe du service (1 à 2 minutes), puis testez :

   ```bash
   kubectl get service hello-service -n app --watch     # Ctrl+C quand EXTERNAL-IP apparait
   IP=$(kubectl get service hello-service -n app -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
   for i in $(seq 1 6); do curl -s http://$IP; done
   ```

### Auto-réparation et mise à l'échelle

5. Dans un second onglet Cloud Shell, surveillez les pods :
   `kubectl get pods -n app -o wide --watch`. Dans le premier, supprimez un pod :

   ```bash
   kubectl delete pod -n app $(kubectl get pods -n app -o name | head -1 | cut -d/ -f2)
   ```

6. Passez le déploiement à **5** répliques depuis la console (**Actions > Scale > Edit
   replicas**). Si un autoscaler existe, que se passe-t-il ?

### Mise à jour progressive et retour arrière

7. Laissez tourner une boucle de test dans le second onglet :

   ```bash
   while true; do curl -s http://$IP | grep Version; sleep 0.5; done
   ```

   (redéfinissez `IP` dans ce nouvel onglet). Dans le premier, passez à la version 2 :

   ```bash
   kubectl set image deployment/hello -n app '*=us-docker.pkg.dev/google-samples/containers/gke/hello-app:2.0'
   kubectl rollout status deployment/hello -n app
   kubectl rollout history deployment/hello -n app
   ```

8. Revenez à la version précédente :

   ```bash
   kubectl rollout undo deployment/hello -n app
   ```

### Mode déclaratif

9. Appliquez le manifeste fourni, qui décrit un déploiement `hello-yaml`, son service
   interne et son autoscaler :

   ```bash
   kubectl apply -f ~/savencia/TP17-deploiement-gke/app.yaml
   kubectl get deploy,svc,hpa -n app
   ```

10. Modifiez `replicas` ou l'image dans une copie du fichier, puis réappliquez-la.
    Observez que seule la différence est appliquée.

## Questions

1. Quelle est la différence entre un **pod**, un **Deployment** et un **Service** ?
2. Qui recrée le pod supprimé à l'étape 5 ?
3. Quel objet Google Cloud a été créé par le service de type LoadBalancer ? Où le voir dans
   la console ?
4. Pourquoi la boucle de l'étape 7 n'affiche-t-elle aucune erreur pendant la mise à jour ?
5. Pourquoi l'autoscaler (HPA) a-t-il besoin de `resources.requests` dans le manifeste ?
6. Quels avantages a le mode déclaratif (fichiers YAML dans Git) sur la console ?
