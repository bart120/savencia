# TP12 – Cloud Storage : classes, versions et cycle de vie

## Objectifs

- Créer un bucket et choisir son emplacement et sa classe de stockage
- Activer la gestion des versions et restaurer un objet
- Écrire des règles de cycle de vie
- Manipuler les objets depuis Cloud Shell

## Prérequis

- Accès à votre projet `inow-gcpform-sXX`

## Consignes

1. Dans **Cloud Storage > Buckets**, créez un bucket :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `inow-gcpform-sXX-donnees` |
   | Type d'emplacement | Région, `europe-west1` |
   | Classe de stockage par défaut | Standard |
   | Empêcher l'accès public | Activé |
   | Contrôle des accès | Uniforme |
   | Protection des données | Gestion des versions des objets activée |

2. Importez un petit fichier depuis votre poste, puis depuis Cloud Shell :

   ```bash
   B=gs://inow-gcpform-sXX-donnees
   echo "version 1" > note.txt
   gcloud storage cp note.txt $B/docs/note.txt
   echo "version 2" > note.txt
   gcloud storage cp note.txt $B/docs/note.txt
   gcloud storage ls -a $B/docs/
   gcloud storage cat $B/docs/note.txt
   ```

3. Supprimez `docs/note.txt` depuis la console, puis restaurez la **version 1** (onglet
   **Historique des versions** de l'objet, ou en copiant la version voulue).

4. Changez la classe d'un objet en **Coldline** depuis la console, puis vérifiez :

   ```bash
   gcloud storage objects describe $B/docs/note.txt --format="value(storage_class)"
   ```

5. Onglet **Cycle de vie** du bucket, ajoutez les règles :

   | Action | Condition |
   |---|---|
   | Définir la classe sur Nearline | Âge 30 jours, classe actuelle Standard |
   | Définir la classe sur Coldline | Âge 90 jours, classe actuelle Nearline |
   | Supprimer l'objet | Âge 365 jours |
   | Supprimer l'objet | Plus de 3 versions plus récentes, état « non actuelle » |

6. Onglet **Autorisations** : observez les rôles hérités du projet. Accordez à un autre
   stagiaire le rôle **Lecteur des objets Storage** sur **ce bucket uniquement**, et
   vérifiez avec lui qu'il peut lire `docs/note.txt`.

## Questions

1. Quelles sont les quatre classes de stockage et leurs durées minimales de conservation ?
2. Région, birégion, multirégion : comment choisir ?
3. Le nom d'un bucket doit être unique dans quel périmètre ?
4. Que coûte la lecture d'un objet en Archive par rapport à Standard ?
5. Quelle différence entre accès **uniforme** et accès **précis** (ACL) ?
6. Comment partager temporairement un objet avec une personne sans compte Google ?
