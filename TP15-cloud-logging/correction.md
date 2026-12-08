# TP15 – Correction

## Console

1. **Explorateur de journaux** : coller la requête > **Exécuter la requête**. Dans
   l'entrée, `protoPayload.authenticationInfo.principalEmail` donne **qui**
   (`stagiaireXX@inow-formation.fr`), `timestamp` donne **quand**,
   `protoPayload.request` le **détail** de la demande. Chaque opération longue produit deux
   entrées (début et fin), d'où le filtre `operation.first=true` utilisé plus loin.
2. Une entrée de journal de pare-feu contient `jsonPayload.connection` (IP et ports source
   et destination, protocole), `jsonPayload.disposition` (`ALLOWED`),
   `jsonPayload.rule_details` (règle, priorité, action) et `jsonPayload.instance`
   (VM et zone). La source est une adresse de `35.235.240.0/20` : la connexion vient d'IAP.
3. Requêtes :

   ```
   resource.type="nat_gateway"
   resource.labels.gateway_name="nat-eu"
   ```

   ```
   resource.type="http_load_balancer"
   resource.labels.url_map_name="lb-web"
   ```

   Les entrées de l'équilibreur portent `httpRequest.status`, `httpRequest.remoteIp`,
   `httpRequest.latency` et `jsonPayload.statusDetails` (par exemple
   `response_sent_by_backend`, ou `failed_to_pick_backend` pendant le test du TP14).
4. **IAM et administration > Journaux d'audit** > cocher **Google Cloud Storage** >
   panneau de droite : **Lecture des données** et **Écriture des données** >
   **Enregistrer**. Les lectures apparaissent avec `methodName` = `storage.objects.get`.
5. **Logging > Métriques basées sur les journaux > Créer une métrique** : type
   **Compteur**, nom `suppressions-vm`, filtre ci-dessus > **Créer une métrique**. La
   métrique ne compte que les événements **postérieurs** à sa création.
6. **Cloud Storage > Créer** le bucket, puis **Routeur de journaux > Créer un récepteur** :
   nom `sink-audit` > service **Bucket Cloud Storage** > `inow-gcpform-sXX-logs` > filtre >
   **Créer un récepteur**. La console accorde à l'**identité du rédacteur** du récepteur le
   droit d'écrire dans le bucket.
   - `_Required` : journaux d'audit d'activité d'administration et d'événements système ;
     non modifiable, conservé 400 jours.
   - `_Default` : tout le reste, conservé 30 jours (modifiable).

Équivalent `gcloud` :

```bash
gcloud logging read \
  'logName:"cloudaudit.googleapis.com%2Factivity" AND protoPayload.methodName:"compute.instances.insert"' \
  --limit=5 --format="table(timestamp,protoPayload.authenticationInfo.principalEmail,protoPayload.resourceName)"

gcloud logging metrics create suppressions-vm \
  --description="Suppressions de VM" \
  --log-filter='logName:"cloudaudit.googleapis.com%2Factivity" AND protoPayload.methodName:"compute.instances.delete" AND operation.first=true'

gcloud logging sinks create sink-audit storage.googleapis.com/inow-gcpform-sXX-logs \
  --log-filter='logName:"cloudaudit.googleapis.com"'
# puis donner roles/storage.objectCreator a l'identite affichee (writerIdentity)
```

## Réponses aux questions

1. **Journaux d'audit.**

   | Type | Contenu | Activé par défaut | Facturé |
   |---|---|---|---|
   | Activité d'administration | Créations, modifications, suppressions, changements IAM | Oui, non désactivable | Non |
   | Événement système | Actions de Google (migration à chaud, autoréparation…) | Oui, non désactivable | Non |
   | Accès aux données | Lectures de configuration et de données utilisateur | **Non** (sauf BigQuery) | Oui, au volume |
   | Refus de règles | Accès refusés par une contrainte de sécurité (VPC Service Controls) | Oui | Non |

2. **Conservation.** 400 jours pour le bucket `_Required`, 30 jours pour `_Default`
   (modifiable jusqu'à 10 ans, avec un coût de stockage au-delà de 30 jours). Pour une
   conservation longue et peu coûteuse : export vers Cloud Storage en classe froide.
3. **Accès aux données désactivé.** Volume potentiellement énorme (chaque lecture d'objet),
   donc coût élevé, et risque d'y journaliser des informations sensibles. On les active
   service par service, là où la traçabilité l'exige.
4. **Délai de l'export.** Vers Cloud Storage, les journaux sont regroupés et écrits **par
   lots horaires**. Les autres destinations (BigQuery, Pub/Sub) sont quasi immédiates.
5. **Destinations.**

   | Destination | Usage |
   |---|---|
   | Bucket Cloud Storage | Archivage long et peu coûteux |
   | BigQuery | Analyse en SQL |
   | Pub/Sub | Envoi vers un SIEM (Splunk, Sentinel…) ou un traitement |
   | Bucket de journaux (Logging) | Centralisation, autre durée de conservation, Log Analytics |
   | Autre projet | Centralisation multi-projets |

6. **Pare-feu ou flux VPC.** Les **journaux de pare-feu** enregistrent les connexions
   autorisées ou refusées **par une règle donnée** (activés règle par règle). Les
   **journaux de flux VPC** échantillonnent **tout le trafic** d'un sous-réseau (volumes,
   latences), pour l'analyse réseau et la sécurité ; ils s'activent sur le sous-réseau.

## Terraform

`main.tf` reprend le TP14 et ajoute :

| Ressource | Objet GCP |
|---|---|
| `google_project_iam_audit_config.storage` | Journaux d'accès aux données pour Cloud Storage |
| `google_logging_metric.suppressions_vm` | Métrique `suppressions-vm-tf` |
| `google_storage_bucket.logs` | Bucket `inow-gcpform-sXX-logs-tf`, passage en Archive après 30 jours |
| `google_logging_project_sink.audit` | Récepteur `sink-audit-tf` |
| `google_storage_bucket_iam_member.sink_writer` | Droit d'écriture de l'identité du récepteur sur le bucket |

Dans la console, le droit d'écriture du récepteur est accordé automatiquement ; avec
Terraform, il faut le déclarer (`writer_identity`).

```bash
cp ~/savencia/TP15-cloud-logging/main.tf ~/tf-infra/
cd ~/tf-infra
terraform plan  -var="project_id=inow-gcpform-sXX"   # 5 to add
terraform apply -var="project_id=inow-gcpform-sXX"
```

Nettoyage :

```bash
terraform destroy -var="project_id=inow-gcpform-sXX"
```

`google_project_iam_audit_config` est retiré au `destroy` : les journaux d'accès aux
données de Cloud Storage sont alors désactivés.
