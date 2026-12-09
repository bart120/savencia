# TP20 – Correction

## Console

1. **Cloud Run > Deploy container > Service** :
   - **Deploy one revision from an existing container image** : Container image URL
     `us-docker.pkg.dev/cloudrun/container/hello`
   - Service name `hello`, Region `europe-west1`
   - **Authentication** : **Allow public access**
   - **Billing** : **Request-based** (CPU alloué seulement pendant les requêtes)
   - **Service scaling** : **Auto scaling**, Minimum number of instances `0`,
     Maximum `3`
   - **Ingress** : **All**
   - **Create**. Le service est prêt en moins d'une minute.
2. La page « It's running! » affiche le nom du service et de la révision, par exemple
   `hello-00001-abc`.
3. **Metrics** : *Request count*, *Request latencies*, *Container instance count*.
   **Logs** : une entrée par requête, avec le code HTTP, la latence et l'adresse du client.
4. **Edit & deploy new revision** > onglet **Variables & Secrets** > **Add variable** :
   `COULEUR` / `bleu`. Décocher **Serve this revision immediately** > **Deploy**.
   Onglet **Revisions** : `hello-00002-xyz` à **0 %**, `hello-00001-abc` toujours à
   **100 %**.
5. **Manage traffic** : `hello-00001-abc` 50 %, `hello-00002-xyz` 50 % > **Save**.
   La boucle affiche les deux révisions, à peu près à parts égales.
6. **Manage traffic** : 100 % sur la nouvelle révision, puis 100 % sur la première.
   Le changement est immédiat : aucune instance n'est redéployée.
7. **Security** > **Authentication** : **Require authentication** > **Save**.
   - Sans jeton : **403**. Le rôle *Cloud Run Invoker* donné à `allUsers` a été retiré.
   - Avec le jeton d'identité de votre compte : **200**. Vous avez le droit
     `run.routes.invoke` par votre rôle Éditeur.

Équivalent `gcloud` :

```bash
gcloud run deploy hello --image=us-docker.pkg.dev/cloudrun/container/hello \
  --region=europe-west1 --allow-unauthenticated --min-instances=0 --max-instances=3
gcloud run deploy hello --image=us-docker.pkg.dev/cloudrun/container/hello \
  --region=europe-west1 --update-env-vars=COULEUR=bleu --no-traffic
gcloud run services update-traffic hello --region=europe-west1 \
  --to-revisions=hello-00001-abc=50,hello-00002-xyz=50
gcloud run services update-traffic hello --region=europe-west1 --to-latest
gcloud run services remove-iam-policy-binding hello --region=europe-west1 \
  --member=allUsers --role=roles/run.invoker
```

## Réponses aux questions

1. **Zéro instance.** Avec un minimum de 0, Cloud Run arrête toutes les instances après
   quelques minutes sans requête. En facturation par requête, le service ne coûte alors
   **rien** (hors stockage de l'image). Le niveau gratuit couvre en plus des millions de
   requêtes par mois.
2. **Démarrage à froid.** La première requête après une période d'inactivité doit attendre
   le démarrage d'une instance (téléchargement de l'image, lancement de l'application).
   Pour le réduire : **minimum d'instances** ≥ 1 (facturé), image légère, application qui
   démarre vite, option **Startup CPU boost**.
3. **Révision.** Un instantané **immuable** du service : image et configuration (variables,
   mémoire, CPU, compte de service…). Toute modification crée une nouvelle révision ; les
   anciennes restent disponibles pour revenir en arrière.
4. **Révision sans trafic.** Tester une version en production avant de l'ouvrir aux
   utilisateurs, via une **URL de tag** propre à la révision. La répartition sert au
   **déploiement canari** (5 % puis 50 % puis 100 %) et aux tests A/B.
5. **403 / 200.** Un service privé exige un **jeton d'identité** (OIDC) d'un compte qui a le
   rôle **Cloud Run Invoker** (`roles/run.invoker`) sur le service. C'est ainsi qu'un autre
   service, un Cloud Scheduler ou un Pub/Sub l'appelle, avec son compte de service.
6. **Choix.**

   | | Cloud Run | App Engine | GKE |
   |---|---|---|---|
   | Unité déployée | Conteneur | Code source (runtimes) ou conteneur (flexible) | Conteneurs + manifestes Kubernetes |
   | Mise à l'échelle | 0 à N, à la requête | 0 à N (standard) | Pods et nœuds à configurer |
   | Exploitation | Aucune | Aucune | Cluster à exploiter (moins en Autopilot) |
   | Limites | Sans état, durée de requête bornée | Une application par projet, **région définitive** | Aucune |
   | Usage | **Choix par défaut** pour les API et sites | Applications existantes | Plateformes multi-services, besoins avancés, portabilité |

## Terraform

`main.tf` crée un service équivalent, `hello-tf`, ouvert au public.

| Ressource | Objet GCP |
|---|---|
| `google_cloud_run_v2_service.hello` | Service `hello-tf`, 0 à 3 instances, variable `COULEUR` |
| `google_cloud_run_v2_service_iam_member.public` | Rôle `roles/run.invoker` donné à `allUsers` |

```bash
mkdir -p ~/tf-run && cd ~/tf-run
cp ~/savencia/TP20-cloud-run/main.tf .
terraform init
terraform apply -var="project_id=inow-gcpform-sXX"
curl -s $(terraform output -raw url) | grep -o 'hello-tf-[0-9a-z-]*' | head -1
```

Changez la valeur de `COULEUR` dans `main.tf` et réappliquez : Terraform crée une nouvelle
révision, qui reçoit tout le trafic.
