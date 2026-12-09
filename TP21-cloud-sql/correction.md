# TP21 – Correction

## Console

1. **SQL > Create instance > Choose PostgreSQL** :
   - **Choose a Cloud SQL edition** : **Enterprise** ; **Edition preset** : **Sandbox**
   - Database version **PostgreSQL 16**
   - **Instance info** : Instance ID `pg-formation`, Password **Generate**, à copier
   - **Choose region and zonal availability** : Region `europe-west1`, **Single zone**
   - **Customize your instance** :
     - **Machine configuration** : **Shared core**, *1 vCPU, 0.614 GB*
     - **Storage** : SSD, **10 GB**
     - **Connections** : **Public IP** coché, aucun réseau dans *Authorized networks*
     - **Data protection** : *Automated daily backups* coché, *Enable point-in-time
       recovery* coché ; **Enable deletion protection** décoché
   - **Create instance**. Environ 10 minutes.
2. **BigQuery Studio** > **+** (nouvel onglet SQL). Le validateur indique *This query will
   process about 100 MB when run* (ordre de grandeur). Résultat : Jacob, Emma, Michael…
   **Job information** : octets traités, octets facturés, durée, *slot time*.
3. **Overview** : *Public IP address*, *Connection name*
   `inow-gcpform-sXX:europe-west1:pg-formation`, *Database version* PostgreSQL 16.
4. `gcloud sql connect` ajoute **temporairement** l'adresse IP de Cloud Shell aux réseaux
   autorisés (5 minutes), puis lance `psql`. Saisir le mot de passe de `postgres`.
   Le `SELECT` affiche les trois fromages.
5. **Cloud SQL Studio** : utilisateur `postgres`, base `boutique`, mot de passe >
   **Authenticate**. Éditeur de requêtes dans le navigateur, sans client à installer.
6. **Backups** > **Create backup** : sauvegarde à la demande, en environ 1 minute.
   Les sauvegardes automatiques sont quotidiennes, conservées 7 jours par défaut.
   La **point-in-time recovery** restaure l'instance (dans une **nouvelle** instance)
   à la seconde près, grâce aux journaux de transactions.
7. **Edit** :
   - **Zonal availability** : *Multiple zones (Highly available)* ;
   - **Connections** : *Private IP*, qui demande un accès privé aux services sur le VPC ;
   - **Maintenance** : jour et heure préférés.

   **Replicas** > **Create read replica**.

Équivalent `gcloud` :

```bash
gcloud sql instances create pg-formation \
  --database-version=POSTGRES_16 --edition=ENTERPRISE \
  --tier=db-f1-micro --region=europe-west1 \
  --storage-type=SSD --storage-size=10 \
  --backup-start-time=02:00 --enable-point-in-time-recovery \
  --root-password='<mot-de-passe>'
gcloud sql databases create boutique --instance=pg-formation
gcloud sql backups create --instance=pg-formation
```

## Réponses aux questions

1. **Responsabilités.**

   | Google | Vous |
   |---|---|
   | Matériel, système, installation de PostgreSQL | Schéma, index, requêtes |
   | Correctifs et mises à jour mineures (fenêtre de maintenance) | Taille de l'instance, choix HA |
   | Sauvegardes automatiques, PITR, bascule HA | Utilisateurs, droits, réseau autorisé |
   | Supervision de base, chiffrement au repos | Tests de restauration, montée de version majeure |

2. **Connexion.** `gcloud sql connect` utilise l'API Cloud SQL pour autoriser l'IP de
   Cloud Shell pendant quelques minutes. Votre compte a le droit de modifier l'instance
   (rôle Éditeur) : c'est l'IAM qui contrôle l'accès, pas seulement le réseau.
3. **Applications.** Par l'**IP privée** de l'instance (même VPC, accès privé aux services)
   et par le **Cloud SQL Auth Proxy** ou les **connecteurs** Cloud SQL (Java, Python, Go,
   Node.js) : connexion chiffrée, autorisée par IAM (`roles/cloudsql.client`), sans liste
   d'IP à gérer. Sur GKE, le proxy tourne en *sidecar* avec Workload Identity ; Cloud Run
   propose l'option **Cloud SQL connections** dans la configuration du service. Le mot de
   passe est stocké dans **Secret Manager**.
4. **HA / réplica.**

   | | Haute disponibilité | Réplica en lecture |
   |---|---|---|
   | But | Survivre à la perte d'une zone | Absorber des lectures, rapprocher les données des utilisateurs |
   | Copie | Synchrone, dans une autre zone de la région | Asynchrone, même région ou autre région |
   | Accessible | Non (secours seulement) | Oui, en lecture seule |
   | Bascule | Automatique, même IP, environ 1 minute | Manuelle (promotion), en cas de sinistre régional |
   | Coût | Environ le double | Une instance de plus |

5. **BigQuery.** Une centaine de Mo (lu dans l'onglet *Job information*). En facturation
   **à la demande**, on paie les **octets lus** par les requêtes (le premier To par mois
   est gratuit) et le stockage. Le mode **capacité** (slots réservés, *editions*) donne un
   coût fixe. Pour réduire les volumes lus : sélectionner seulement les colonnes utiles,
   **partitionner** et **regrouper** (*clustering*) les tables.
6. **Choix du service.**

   | Besoin | Service |
   |---|---|
   | Site de commande en ligne (relationnel, transactions) | **Cloud SQL** (ou AlloyDB pour plus de performance) |
   | Millions de mesures de capteurs par seconde | **Bigtable** (NoSQL clé-valeur, très gros débit) |
   | Base relationnelle mondiale, fortement cohérente | **Spanner** |
   | Analyse de plusieurs années de ventes | **BigQuery** (entrepôt de données) |
   | Profils d'une application mobile, synchronisation | **Firestore** (documents, SDK mobiles) |

## Terraform

`main.tf` crée une instance équivalente, `pg-formation-tf`, avec une base et un
utilisateur.

| Ressource | Objet GCP |
|---|---|
| `google_sql_database_instance.pg` | PostgreSQL 16, Enterprise, `db-f1-micro`, zonale, sauvegardes et PITR |
| `google_sql_database.boutique` | Base `boutique` |
| `google_sql_user.app` | Utilisateur `app`, mot de passe passé en variable |

```bash
mkdir -p ~/tf-sql && cd ~/tf-sql
cp ~/savencia/TP21-cloud-sql/main.tf .
terraform init
terraform apply -var="project_id=inow-gcpform-sXX" -var="db_password=<mot-de-passe>"
```

La création prend environ 10 minutes. Le mot de passe est enregistré **en clair** dans
le fichier d'état Terraform : en entreprise, on stocke l'état dans un bucket protégé, et
le mot de passe dans Secret Manager.
