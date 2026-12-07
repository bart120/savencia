# Formation Google Cloud – Savencia

Travaux pratiques de la formation. Chaque TP se trouve dans son propre dossier :

| Fichier | Contenu |
|---|---|
| `enonce.md` | Objectifs et consignes du TP |
| `correction.md` | Correction détaillée (console) et réponses aux questions |
| `main.tf` | Correction Terraform |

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

## Utiliser les corrections Terraform

Les fichiers `main.tf` sont **cumulatifs** : celui d'un TP contient tout ce qui a été construit
dans les TP précédents, plus les nouveautés du TP. On travaille donc dans **un seul dossier**
dans Cloud Shell, et on y remplace `main.tf` à chaque TP.

```bash
# Une seule fois
git clone https://github.com/bart120/savencia.git
mkdir -p ~/tf-tp && cd ~/tf-tp

# A chaque TP (exemple : TP01)
cp ~/savencia/TP01-creation-vm/main.tf .
terraform init
terraform plan  -var="project_id=inow-gcpform-sXX"
terraform apply -var="project_id=inow-gcpform-sXX"
```

Les ressources créées par Terraform portent le suffixe **`-tf`** : elles cohabitent avec celles
créées dans la console sans conflit de nom.

**Nettoyage :** `terraform destroy -var="project_id=inow-gcpform-sXX"` et suppression
des ressources créées dans la console (voir TP08).
