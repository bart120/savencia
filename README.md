# Formation Google Cloud – Savencia

Travaux pratiques de la formation. Chaque TP se trouve dans son propre dossier :

| Fichier | Contenu |
|---|---|
| `enonce.md` | Objectifs et consignes du TP |
| `correction.md` | Correction détaillée (console) et réponses aux questions |
| `main.tf` | Correction Terraform |
| `*.yaml` | Manifestes Kubernetes, appliqués avec `kubectl apply -f` |

## Votre environnement

- Console : https://console.cloud.google.com
- Votre projet : `inow-gcpform-sXX` (XX = votre numéro de stagiaire)
- Région : `europe-west1` – zone : `europe-west1-b`

## Travaux pratiques – Compute Engine

| TP | Sujet |
|---|---|
| [TP01](TP01-creation-vm) | Créer une VM |
| [TP02](TP02-verification-vm) | Vérifier la VM (SSH, nginx, journaux) |
| [TP03](TP03-cycle-de-vie-vm) | Cycle de vie d'une VM |
| [TP04](TP04-image-personnalisee) | Image personnalisée |
| [TP05](TP05-modele-instance) | Modèle d'instance |
| [TP06](TP06-verification-etat-pare-feu) | Vérification d'état et pare-feu |
| [TP07](TP07-groupe-instances-autoscaling) | Groupe d'instances géré et autoscaling |
| [TP08](TP08-test-de-charge) | Test de charge et auto-réparation |

## Travaux pratiques – Réseau, stockage et supervision

| TP | Sujet |
|---|---|
| [TP09](TP09-vpc-sous-reseaux) | VPC personnalisé et sous-réseaux |
| [TP10](TP10-vm-privee-cloud-nat) | VM privée et Cloud NAT |
| [TP11](TP11-equilibreur-de-charge) | Équilibreur de charge d'application externe |
| [TP12](TP12-cloud-storage) | Cloud Storage : classes, versions et cycle de vie |
| [TP13](TP13-disques-instantanes) | Disques persistants et instantanés |
| [TP14](TP14-cloud-monitoring) | Cloud Monitoring : métriques, tableau de bord et alertes |
| [TP15](TP15-cloud-logging) | Cloud Logging : journaux d'audit, pare-feu et export |

## Travaux pratiques – GKE, applications et données

| TP | Sujet |
|---|---|
| [TP16](TP16-cluster-gke) | Créer un cluster GKE Standard |
| [TP17](TP17-deploiement-gke) | Déployer une application sur GKE |
| [TP18](TP18-stockage-pools-gke) | Stockage persistant et pools de nœuds |
| [TP19](TP19-supervision-sauvegarde-gke) | Superviser et sauvegarder GKE |
| [TP20](TP20-cloud-run) | Cloud Run : déployer un conteneur sans serveur |
| [TP21](TP21-cloud-sql) | Cloud SQL et aperçu de BigQuery |
| [TP22](TP22-etude-de-cas-gke) | Étude de cas : une application multi-services sur GKE |

## Utiliser les corrections Terraform

Les fichiers `main.tf` sont **cumulatifs** : celui d'un TP contient tout ce qui a été construit
dans les TP précédents de la même série, plus les nouveautés du TP. On travaille donc dans
**un dossier par série** dans Cloud Shell, et on y remplace `main.tf` à chaque TP :

| Série | Dossier de travail |
|---|---|
| TP01 à TP08 (Compute Engine) | `~/tf-tp` |
| TP09 à TP15 (réseau, stockage, supervision) | `~/tf-infra` |
| TP16, TP18, TP19 (GKE) | `~/tf-gke` |
| TP20 (Cloud Run) | `~/tf-run` |
| TP21 (Cloud SQL) | `~/tf-sql` |

```bash
# Une seule fois
git clone https://github.com/bart120/savencia.git
mkdir -p ~/tf-tp && cd ~/tf-tp

# A chaque TP (exemple : TP01)
cp ~/savencia/TP01-creation-vm/main.tf .
terraform init
terraform plan  -var="project_id=inow-gcpform-sXX"
terraform apply -var="project_id=inow-gcpform-sXX"

# Serie suivante (a partir du TP09)
mkdir -p ~/tf-infra && cd ~/tf-infra
cp ~/savencia/TP09-vpc-sous-reseaux/main.tf .
terraform init
```

Pour mettre à jour le dépôt local : `cd ~/savencia && git pull`.

Les ressources créées par Terraform portent le suffixe **`-tf`** : elles cohabitent avec celles
créées dans la console sans conflit de nom.

**Nettoyage :** `terraform destroy -var="project_id=inow-gcpform-sXX"` dans chaque dossier
de travail, et suppression des ressources créées dans la console (voir TP08, TP15 et TP22).
