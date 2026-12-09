# TP20 – Cloud Run : déployer un conteneur sans serveur

## Objectifs

- Déployer une image de conteneur sur Cloud Run
- Observer la mise à l'échelle jusqu'à zéro
- Gérer les **révisions** et répartir le trafic entre elles
- Restreindre l'accès au service avec IAM

## Prérequis

- Aucun

> Les libellés de la console sont indiqués en anglais.

## Consignes

### Premier déploiement

1. Dans **Cloud Run**, cliquez sur **Deploy container** et choisissez **Service** :

   | Paramètre | Valeur |
   |---|---|
   | Container image URL | `us-docker.pkg.dev/cloudrun/container/hello` |
   | Service name | `hello` |
   | Region | `europe-west1` |
   | Authentication | **Allow public access** (accès sans authentification) |
   | Billing | **Request-based** |
   | Service scaling | Auto scaling, minimum **0**, maximum **3** |
   | Ingress | **All** |

2. Ouvrez l'URL du service (`https://hello-xxxx.europe-west1.run.app`). Notez le nom de
   la **révision** affiché par la page.

3. Dans l'onglet **Metrics** du service, repérez le nombre de requêtes, la latence et le
   nombre d'instances de conteneur. Dans l'onglet **Logs**, retrouvez votre requête.

### Révisions et trafic

4. Cliquez sur **Edit & deploy new revision** :
   - onglet **Variables & Secrets** : ajoutez la variable `COULEUR` = `bleu` ;
   - décochez **Serve this revision immediately**.

   Déployez, puis ouvrez l'onglet **Revisions** : quelle part du trafic reçoit la nouvelle
   révision ?

5. Avec **Manage traffic**, envoyez **50 %** du trafic à chaque révision. Testez dans
   Cloud Shell :

   ```bash
   URL=$(gcloud run services describe hello --region=europe-west1 --format='value(status.url)')
   for i in $(seq 1 10); do curl -s $URL | grep -o 'hello-0000[0-9]-[a-z0-9]*' | head -1; done
   ```

6. Envoyez **100 %** du trafic à la nouvelle révision, puis revenez à **100 %** sur la
   première : c'est un retour arrière instantané.

### Accès

7. Dans l'onglet **Security**, passez l'authentification à **Require authentication**.
   Testez :

   ```bash
   curl -s -o /dev/null -w "%{http_code}\n" $URL
   curl -s -o /dev/null -w "%{http_code}\n" -H "Authorization: Bearer $(gcloud auth print-identity-token)" $URL
   ```

## Questions

1. Combien d'instances tournent quand personne n'appelle le service ? Combien coûte-t-il
   alors ?
2. Qu'est-ce qu'un **démarrage à froid** ? Comment le réduire ?
3. Qu'est-ce qu'une **révision** ? Que se passe-t-il quand on modifie une variable
   d'environnement ?
4. À quoi sert le déploiement d'une révision sans trafic ? Citez un usage de la répartition
   50/50.
5. Pourquoi le premier `curl` de l'étape 7 renvoie-t-il 403 et le second 200 ? Quel rôle
   IAM faut-il donner à un compte qui doit appeler le service ?
6. Pour une nouvelle application web, que choisir entre **Cloud Run**, **App Engine** et
   **GKE** ?
