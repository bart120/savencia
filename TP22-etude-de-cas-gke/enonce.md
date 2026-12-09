# TP22 – Étude de cas : une application multi-services sur GKE

## Objectifs

- Déployer une application réelle composée d'une dizaine de microservices
- Retrouver son architecture à partir des objets Kubernetes
- Observer son comportement : journaux, métriques, panne d'un service, montée en charge
- Proposer une architecture de production
- Nettoyer toutes les ressources de la formation

## Prérequis

- TP16 terminé : le cluster `gke-std` est prêt
- L'espace de noms `app` des TP précédents est supprimé (il libère une adresse IP et des
  ressources) :

  ```bash
  kubectl delete namespace app
  ```

> Les libellés de la console sont indiqués en anglais.

## L'application

*Online Boutique* est une application de démonstration publiée par Google : un site de
vente en ligne de 11 microservices écrits en Go, C#, Node.js, Python et Java, qui
communiquent en gRPC. Un générateur de charge simule des clients en continu.

## Consignes

### Déploiement

1. Déployez l'application dans son propre espace de noms :

   ```bash
   kubectl create namespace boutique
   kubectl apply -n boutique -f https://raw.githubusercontent.com/GoogleCloudPlatform/microservices-demo/v0.10.7/release/kubernetes-manifests.yaml
   kubectl get pods -n boutique --watch      # Ctrl+C quand tout est Running
   ```

2. Récupérez l'adresse externe du service `frontend-external`, ouvrez-la dans le
   navigateur et passez une commande.

### Architecture

3. Listez les services :

   ```bash
   kubectl get deploy,svc -n boutique
   ```

   Dans **Kubernetes Engine > Workloads** et **Gateways, Services & Ingress**, filtrez sur
   l'espace de noms `boutique`.

4. Dessinez l'architecture : quel service appelle quel autre ? Aidez-vous des variables
   d'environnement du déploiement `frontend` :

   ```bash
   kubectl get deploy frontend -n boutique -o jsonpath='{range .spec.template.spec.containers[0].env[*]}{.name}={.value}{"\n"}{end}'
   ```

   Quels services sont exposés à l'extérieur ? Où sont stockés les paniers ?

### Exploitation

5. Dans **Logs Explorer**, affichez les journaux du service de paiement :

   ```
   resource.type="k8s_container"
   resource.labels.namespace_name="boutique"
   resource.labels.container_name="server"
   labels."k8s-pod/app"="checkoutservice"
   ```

6. Dans l'onglet **Observability** du cluster, filtrez sur `boutique` : quels services
   consomment le plus de CPU et de mémoire ?

7. **Panne d'un service.** Arrêtez le service des devises, puis rechargez le site :

   ```bash
   kubectl scale deployment currencyservice -n boutique --replicas=0
   ```

   Que voit l'utilisateur ? Remettez une réplique.

8. **Perte de données.** Ajoutez un article au panier, supprimez le pod `redis-cart`, puis
   rechargez le panier :

   ```bash
   kubectl delete pod -n boutique -l app=redis-cart
   ```

9. **Montée en charge.** Passez `frontend` à 3 répliques et observez leur répartition sur
   les nœuds :

   ```bash
   kubectl scale deployment frontend -n boutique --replicas=3
   kubectl get pods -n boutique -l app=frontend -o wide
   ```

### Architecture de production

10. En groupe, proposez une version « production » de cette application sur Google Cloud.
    Pensez à : type de cluster, stockage des paniers, exposition HTTPS, sécurité des
    échanges, identités des services, déploiements, supervision, sauvegarde, coûts.

### Nettoyage de la formation

11. Supprimez, dans cet ordre :

    | Ressource | Où |
    |---|---|
    | Espace de noms `boutique` | `kubectl delete namespace boutique` (supprime l'équilibreur) |
    | Plans de restauration puis de sauvegarde, et leurs sauvegardes | **Backup for GKE** |
    | Cluster `gke-std` | **Kubernetes Engine > Clusters** |
    | Service `hello` | **Cloud Run** |
    | Instance `pg-formation` | **SQL** |
    | Ressources Terraform | `terraform destroy -var="project_id=inow-gcpform-sXX"` dans `~/tf-gke`, `~/tf-run`, `~/tf-sql` |

12. Vérifiez qu'il ne reste rien de facturé : **Compute Engine > VM instances** et
    **Disks**, **VPC network > IP addresses**, **Network services > Load balancing**.

## Questions

1. Combien de services l'application comporte-t-elle ? Lesquels sont exposés à
   l'extérieur, et pourquoi si peu ?
2. Comment `frontend` trouve-t-il les autres services ?
3. Que s'est-il passé quand `currencyservice` était arrêté ? Qu'aurait-il fallu pour que
   le site reste utilisable ?
4. Pourquoi le panier a-t-il été perdu à l'étape 8 ? Comment l'éviter ?
5. Quelle architecture de production proposez-vous (étape 10) ?
6. Pourquoi faut-il supprimer les espaces de noms **avant** le cluster ?
