# TP22 – Correction

## Déploiement

1. Une douzaine de pods passent `Running` en 2 à 4 minutes. Si des pods restent
   `Pending`, `kubectl describe pod` indique en général *Insufficient cpu* : il manque
   un nœud (voir `pool-2` au TP18).
2. `kubectl get svc frontend-external -n boutique` : l'adresse apparaît dans
   `EXTERNAL-IP` après 1 à 2 minutes. La boutique affiche des produits, un panier, un
   changement de devise, une commande avec confirmation.

## Architecture

3. 12 déploiements (11 microservices et le générateur de charge `loadgenerator`), 12
   services. Un seul de type `LoadBalancer` : `frontend-external`.
4. Architecture :

   ```
   Internet -> frontend-external (LoadBalancer) -> frontend
   frontend -> productcatalogservice, currencyservice, cartservice, recommendationservice,
               shippingservice, checkoutservice, adservice
   cartservice -> redis-cart
   checkoutservice -> productcatalogservice, cartservice, currencyservice,
                      shippingservice, paymentservice, emailservice
   recommendationservice -> productcatalogservice
   loadgenerator -> frontend
   ```

   Les paniers sont dans **Redis** (`redis-cart`), dont les données sont dans un volume
   `emptyDir`, c'est-à-dire sur le disque du nœud, pour la durée de vie du pod.

## Exploitation

5. Les journaux de `checkoutservice` montrent chaque commande : `payment went through`,
   `order confirmation email sent`.
6. Les plus gourmands : `loadgenerator`, `frontend`, `adservice` (Java) et
   `recommendationservice`.
7. Sans `currencyservice`, la page d'accueil renvoie une **erreur 500** : le frontend en a
   besoin pour afficher chaque prix. L'architecture n'a ni réplique de secours, ni
   dégradation progressive (afficher le prix dans la devise de base, par exemple).
   `kubectl scale deployment currencyservice -n boutique --replicas=1` rétablit le site.
8. Le panier est **vide** : Redis gardait les données en mémoire et dans un `emptyDir`,
   détruits avec le pod.
9. Trois pods `frontend`, en principe répartis sur plusieurs nœuds. Le service
   `frontend-external` les ajoute automatiquement à l'équilibrage.

## Nettoyage

11. Commandes équivalentes :

    ```bash
    kubectl delete namespace boutique
    gcloud beta container backup-restore restore-plans delete rp-app --location=europe-west1
    gcloud beta container backup-restore backup-plans delete bp-app --location=europe-west1
    gcloud container clusters delete gke-std --zone=europe-west1-b
    gcloud run services delete hello --region=europe-west1
    gcloud sql instances delete pg-formation
    ```

    Pour un plan de sauvegarde qui contient des sauvegardes, la console propose de les
    supprimer en même temps ; en ligne de commande, supprimez d'abord les sauvegardes
    (`backup-restore backups delete`).
12. Aucune VM `gke-…`, aucun disque `pvc-…`, aucune adresse ni équilibreur restants.
    Un disque `pvc-…` encore présent est un volume orphelin : supprimez-le.

## Réponses aux questions

1. **Services.** 11 microservices (plus le générateur de charge). Seul `frontend` est exposé :
   les autres sont des services internes (`ClusterIP`). Moins de points d'entrée, c'est
   moins de surface d'attaque, et un seul endroit où placer le HTTPS et le pare-feu
   applicatif.
2. **Découverte.** Par le **DNS interne** de Kubernetes : chaque service a un nom stable
   (`productcatalogservice:3550`, ou en entier
   `productcatalogservice.boutique.svc.cluster.local`), passé au frontend par des variables
   d'environnement. Le Service répartit ensuite les appels entre les pods.
3. **Panne.** Dépendance synchrone sans solution de repli : la panne d'un petit service
   rend tout le site indisponible. Remèdes : **plusieurs répliques** réparties sur des
   zones, un **PodDisruptionBudget**, des sondes de disponibilité, et côté code des
   délais d'expiration, des tentatives et un mode dégradé (*circuit breaker*). Un maillage
   de services (**Cloud Service Mesh**) peut ajouter les tentatives et les délais sans
   modifier le code.
4. **Panier perdu.** Les données vivaient dans le pod. Les sortir du cluster dans un
   service géré : **Memorystore for Redis** (avec réplication), ou une base comme
   **Cloud SQL**, **Spanner**, **Firestore**. À défaut, un StatefulSet Redis avec un
   volume persistant.
5. **Architecture de production** (exemple) :

   | Sujet | Choix |
   |---|---|
   | Cluster | GKE **Autopilot** ou Standard **régional**, nœuds privés, canal Regular ou Stable, fenêtres de maintenance |
   | Données | Paniers dans **Memorystore for Redis** ; commandes dans **Cloud SQL** (HA, IP privée, Auth Proxy) |
   | Exposition | **Gateway** ou **Ingress** : équilibreur d'application externe global, **IP statique**, **certificat géré**, **Cloud Armor**, Cloud CDN pour les images |
   | Sécurité | **Workload Identity** (un compte de service par microservice), **Secret Manager**, Network Policies, Binary Authorization |
   | Déploiement | Images dans **Artifact Registry**, **Cloud Build** et **Cloud Deploy** (ou Argo CD), déploiements canari |
   | Résilience | 2 répliques minimum par service, HPA, PodDisruptionBudget, répartition sur 3 zones |
   | Supervision | Cloud Monitoring et Logging, **Managed Prometheus**, SLO et alertes, Cloud Trace |
   | Sauvegarde | **Backup for GKE** planifié, sauvegardes Cloud SQL et PITR |
   | Coûts | Autopilot, ou nœuds Spot pour les charges interruptibles, autoscaling des nœuds, budgets |
   | Réseau | **Shared VPC**, connexion privée vers le réseau de l'entreprise (VPN ou Interconnect) |

6. **Ordre de suppression.** Les services `LoadBalancer` et les volumes persistants
   créent des ressources **Compute Engine** (règles de transfert, adresses, disques). En
   supprimant l'espace de noms, GKE les supprime proprement. Si on supprime le cluster
   d'abord, plus rien ne les supprime : ils restent, orphelins et facturés.

## Terraform

Rien de nouveau côté infrastructure : l'application est décrite par le fichier de
manifestes publié avec elle. Pour l'architecture de production, Terraform décrirait le
cluster, Memorystore, Cloud SQL, l'adresse IP, Cloud Armor, les comptes de service et
leurs liaisons Workload Identity.
