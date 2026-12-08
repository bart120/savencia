# TP15 – Cloud Logging : journaux d'audit, pare-feu et export

## Objectifs

- Écrire des requêtes dans Logs Explorer
- Retrouver qui a fait quoi grâce aux journaux d'audit
- Lire les journaux de pare-feu, de Cloud NAT et de l'équilibreur de charge
- Créer une métrique basée sur les journaux
- Exporter des journaux vers Cloud Storage

## Prérequis

- TP09 à TP14 terminés

## Consignes

1. **Journaux d'audit.** Dans **Logging > Explorateur de journaux**, affichez les journaux
   **Activité d'administration** du projet, puis retrouvez **qui** a créé `vm-prive` et
   **quand**. Requête de départ :

   ```
   logName:"cloudaudit.googleapis.com%2Factivity"
   protoPayload.methodName:"compute.instances.insert"
   ```

2. **Pare-feu.** Connectez-vous en SSH à `vm-prive`, puis retrouvez la connexion dans les
   journaux de la règle `vpc-formation-allow-ssh-iap` :

   ```
   logName:"compute.googleapis.com%2Ffirewall"
   jsonPayload.rule_details.reference:"vpc-formation-allow-ssh-iap"
   ```

   Quelles informations contient une entrée (adresses, ports, VM, règle) ?

3. **Cloud NAT et équilibreur.** Écrivez une requête pour chacun :
   - les traductions de `nat-eu` (type de ressource **Cloud NAT Gateway**) ;
   - les requêtes reçues par `lb-web` (type de ressource **Application Load Balancer
     Rule**), avec leur code HTTP. Générez du trafic avec `curl` si besoin.

4. **Accès aux données.** Dans **IAM et administration > Journaux d'audit**, activez pour
   **Google Cloud Storage** les journaux **Lecture des données** et **Écriture des données**.
   Lisez un objet de votre bucket (`gcloud storage cat …`) et retrouvez l'accès dans les
   journaux (`logName:"cloudaudit.googleapis.com%2Fdata_access"`).

5. **Métrique basée sur les journaux.** Créez la métrique de type **Compteur**
   `suppressions-vm`, avec le filtre :

   ```
   logName:"cloudaudit.googleapis.com%2Factivity"
   protoPayload.methodName:"compute.instances.delete"
   operation.first=true
   ```

   Supprimez puis recréez une VM de test, et affichez la métrique dans l'Explorateur de
   métriques (`logging/user/suppressions-vm`).

6. **Export.** Créez un bucket `inow-gcpform-sXX-logs` (région `europe-west1`), puis dans
   **Logging > Routeur de journaux**, un récepteur :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `sink-audit` |
   | Destination | Bucket Cloud Storage `inow-gcpform-sXX-logs` |
   | Filtre d'inclusion | `logName:"cloudaudit.googleapis.com"` |

   Observez les récepteurs `_Required` et `_Default` déjà présents.

## Questions

1. Quels sont les quatre types de journaux d'audit ? Lesquels sont activés par défaut, et
   lesquels sont facturés ?
2. Combien de temps les journaux sont-ils conservés par défaut ?
3. Pourquoi les journaux d'accès aux données sont-ils désactivés par défaut ?
4. Pourquoi les fichiers n'apparaissent-ils pas tout de suite dans le bucket d'export ?
5. Quelles autres destinations un récepteur peut-il viser, et pour quel usage ?
6. Journaux de pare-feu et journaux de flux VPC : quelle différence ?

## Nettoyage

Les ressources de ces TP sont facturées tant qu'elles existent. À supprimer, **dans cet
ordre** :

1. Équilibreur de charge : `lb-web` (supprimez aussi le service de backend `be-web`
   et la vérification d'état `hc-web` proposés à la suppression), puis l'adresse `ip-lb`
2. Groupe d'instances `mig-web`, puis le modèle `tpl-web-v1`
3. VM `vm-prive`, disques `disk-data` et `disk-restaure`, instantané `snap-data`,
   programmation `snap-quotidien`
4. Passerelle `nat-eu` et routeur `router-eu`
5. Règles de pare-feu `vpc-formation-*`, sous-réseaux, puis le réseau `vpc-formation`
6. Test de disponibilité, règles d'alerte, récepteur `sink-audit`, buckets
7. Côté Terraform : `terraform destroy -var="project_id=inow-gcpform-sXX"` dans `~/tf-infra`
