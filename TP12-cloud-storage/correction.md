# TP12 – Correction

## Console

1. **Cloud Storage > Buckets > Créer** :
   - Nom `inow-gcpform-sXX-donnees` > **Continuer**
   - Type d'emplacement **Région** > `europe-west1` > **Continuer**
   - Classe **Standard** > **Continuer**
   - **Appliquer la protection contre l'accès public** cochée, contrôle **Uniforme**
   - Protection des données : **Gestion des versions des objets** (laisser les valeurs par
     défaut du nombre de versions)
   - **Créer**
2. `gcloud storage ls -a` liste les **deux générations** de l'objet (numéros après `#`).
   `cat` affiche la version courante, « version 2 ».
3. Après suppression, l'objet n'est plus visible, mais ses versions restent **non actuelles**.
   Cochez **Afficher les données supprimées**, ouvrez l'objet > **Historique des versions** >
   sur la version 1, **Restaurer**. En ligne de commande :

   ```bash
   gcloud storage ls -a $B/docs/note.txt
   gcloud storage cp $B/docs/note.txt#<generation_v1> $B/docs/note.txt
   ```

4. Objet > **Modifier la classe de stockage** > Coldline > **Enregistrer**. La commande
   renvoie `COLDLINE`. Équivalent :
   `gcloud storage objects update $B/docs/note.txt --storage-class=COLDLINE`
5. Onglet **Cycle de vie** > **Ajouter une règle** (quatre fois). Les règles s'appliquent
   en tâche de fond (une fois par jour environ), pas immédiatement.
6. Onglet **Autorisations** > **Accorder l'accès** : `stagiaireYY@inow-formation.fr`, rôle
   **Lecteur des objets Storage**. Le stagiaire YY lit l'objet avec
   `gcloud storage cat gs://inow-gcpform-sXX-donnees/docs/note.txt`, mais ne voit pas les
   autres ressources du projet.

Équivalent `gcloud` :

```bash
gcloud storage buckets create gs://inow-gcpform-sXX-donnees \
  --location=europe-west1 --default-storage-class=STANDARD \
  --uniform-bucket-level-access --public-access-prevention

gcloud storage buckets update gs://inow-gcpform-sXX-donnees --versioning

gcloud storage buckets update gs://inow-gcpform-sXX-donnees \
  --lifecycle-file=cycle-de-vie.json

gcloud storage buckets add-iam-policy-binding gs://inow-gcpform-sXX-donnees \
  --member=user:stagiaireYY@inow-formation.fr --role=roles/storage.objectViewer
```

## Réponses aux questions

1. **Classes.**

   | Classe | Durée minimale facturée | Usage |
   |---|---|---|
   | Standard | aucune | Données consultées fréquemment |
   | Nearline | 30 jours | Lecture environ une fois par mois |
   | Coldline | 90 jours | Lecture environ une fois par trimestre |
   | Archive | 365 jours | Archivage légal, reprise après sinistre |

   Les quatre classes ont la même latence (millisecondes) et la même durabilité ; seuls
   le prix du stockage et le prix de lecture changent. **Autoclass** peut gérer les
   transitions automatiquement.
2. **Emplacement.** **Région** : coût le plus bas, données au plus près des VM.
   **Birégion** : deux régions précises (par exemple Belgique + Pays-Bas), haute
   disponibilité tout en restant en Europe. **Multirégion** (`EU`) : disponibilité
   maximale, pour des contenus servis largement.
3. **Unicité.** Le nom d'un bucket est unique **dans tout Google Cloud**, tous clients
   confondus. D'où l'usage du préfixe du projet.
4. **Coût de lecture.** Standard : lecture gratuite (hors sortie réseau). Les autres classes
   facturent la **récupération** au Go, d'autant plus cher que la classe est froide ;
   en contrepartie, le stockage y est bien moins cher.
5. **Uniforme ou précis.** Uniforme : uniquement IAM, au niveau du bucket (recommandé, plus
   simple à auditer). Précis : IAM + ACL par objet (hérité d'anciens usages).
6. **Partage temporaire.** Une **URL signée** : lien à durée de validité limitée, généré
   avec les droits d'un compte de service.
   `gcloud storage sign-url gs://…/docs/note.txt --duration=1h --private-key-file=cle.json`

## Terraform

`main.tf` reprend le TP11 et ajoute :

| Ressource | Objet GCP |
|---|---|
| `google_storage_bucket.donnees` | Bucket `inow-gcpform-sXX-donnees-tf`, versions, 4 règles `lifecycle_rule` |
| `google_storage_bucket_object.bienvenue` | Objet `docs/bienvenue.txt` |

`force_destroy = true` autorise `terraform destroy` à supprimer le bucket même s'il contient
des objets : pratique en formation, à éviter en production.

```bash
cp ~/savencia/TP12-cloud-storage/main.tf ~/tf-infra/
cd ~/tf-infra
terraform plan  -var="project_id=inow-gcpform-sXX"   # 2 to add
terraform apply -var="project_id=inow-gcpform-sXX"
gcloud storage ls -r $(terraform output -raw bucket_donnees)
```
