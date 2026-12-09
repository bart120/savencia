# TP21 – Cloud SQL et aperçu de BigQuery

## Objectifs

- Créer une instance **Cloud SQL pour PostgreSQL** et comprendre ses options
- Se connecter depuis Cloud Shell et créer une base
- Sauvegarder l'instance et repérer les options de haute disponibilité
- Lancer une requête analytique dans **BigQuery**

## Prérequis

- Aucun

> Les libellés de la console sont indiqués en anglais.

## Consignes

### Création de l'instance

1. Dans **SQL**, cliquez sur **Create instance**, puis **Choose PostgreSQL** :

   | Paramètre | Valeur |
   |---|---|
   | Cloud SQL edition | **Enterprise** |
   | Edition preset | **Sandbox** |
   | Database version | PostgreSQL 16 |
   | Instance ID | `pg-formation` |
   | Password (utilisateur `postgres`) | à générer, puis à noter |
   | Region / Zonal availability | `europe-west1` / **Single zone** |
   | Machine configuration | **Shared core**, 1 vCPU, 0,614 Go |
   | Storage | SSD, **10 Go** |
   | Connections | **Public IP**, aucun réseau autorisé |
   | Data protection | Sauvegardes automatiques **activées**, protection contre la suppression **désactivée** |

   La création prend environ 10 minutes : passez à la partie BigQuery en attendant.

### BigQuery (pendant la création)

2. Ouvrez **BigQuery > BigQuery Studio**. Dans un nouvel onglet de requête, collez :

   ```sql
   SELECT name, SUM(number) AS total
   FROM `bigquery-public-data.usa_names.usa_1910_current`
   WHERE year >= 2000
   GROUP BY name
   ORDER BY total DESC
   LIMIT 10;
   ```

   Avant de lancer, lisez en haut à droite le **volume de données** que la requête va
   traiter. Lancez-la, puis ouvrez l'onglet **Job information**.

### Connexion et base de données

3. Une fois l'instance prête, repérez dans **Overview** : l'adresse IP publique, le nom de
   connexion (`projet:region:instance`), la version.

4. Dans Cloud Shell :

   ```bash
   gcloud sql connect pg-formation --user=postgres
   ```

   Puis dans `psql` :

   ```sql
   CREATE DATABASE boutique;
   \c boutique
   CREATE TABLE produits (id SERIAL PRIMARY KEY, nom TEXT, prix NUMERIC(8,2));
   INSERT INTO produits (nom, prix) VALUES ('Brie', 4.90), ('Camembert', 3.50), ('Roquefort', 6.20);
   SELECT * FROM produits;
   \q
   ```

5. Dans la console, ouvrez **Cloud SQL Studio** et relancez le `SELECT` sur la base
   `boutique`.

### Sauvegarde et disponibilité

6. Dans **Backups**, créez une sauvegarde à la demande. Repérez la planification des
   sauvegardes automatiques et la récupération à un instant donné (*point-in-time
   recovery*).

7. Dans **Edit**, repérez sans les activer : la **haute disponibilité** (Multiple zones),
   l'**adresse IP privée**, la **fenêtre de maintenance**. Dans **Replicas**, repérez la
   création d'un **réplica en lecture**.

## Questions

1. Qu'est-ce que Google gère pour vous dans Cloud SQL ? Que reste-t-il à votre charge ?
2. Comment `gcloud sql connect` a-t-il pu se connecter alors qu'aucun réseau n'était
   autorisé ?
3. Comment une application sur GKE ou Cloud Run devrait-elle se connecter à l'instance ?
4. Quelle différence entre la **haute disponibilité** et un **réplica en lecture** ?
5. Combien de données la requête BigQuery a-t-elle traitées ? Comment BigQuery est-il
   facturé ?
6. Quel service choisir pour : un site de commande en ligne ; des millions de mesures de
   capteurs par seconde ; une base mondiale fortement cohérente ; l'analyse de plusieurs
   années de ventes ; les profils d'une application mobile ?
