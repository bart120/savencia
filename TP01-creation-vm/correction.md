# TP01 – Correction

## Console

1. **Compute Engine > Instances de VM > Créer une instance**.
   La première ouverture peut prendre une minute (activation de l'API Compute Engine).
2. Section **Configuration de la machine** :
   - Nom : `vm-tp1`
   - Libellés : **Ajouter un libellé** > `env` = `formation`
   - Région `europe-west1`, zone `europe-west1-b`
   - Série **E2**, type **`e2-small`** (2 vCPU partagés, 2 Go de mémoire)
3. Section **Système d'exploitation et stockage** > **Modifier** :
   - Système d'exploitation **Debian**, version **Debian GNU/Linux 12 (bookworm)**
   - Type **Disque persistant équilibré**, taille **10 Go**
4. Section **Sécurité** > **Identité et accès aux API** : laisser le **compte de service Compute Engine par défaut**.
5. Section **Mise en réseau** > **Pare-feu** : cocher **Autoriser le trafic HTTP**.
6. Section **Avancé** > **Automatisation** > **Script de démarrage** : coller le script de l'énoncé.
   La première ligne doit être exactement `#!/bin/bash`.
7. **Code équivalent** (en haut à droite) : onglets *gcloud*, *REST* et *Terraform*.
8. **Créer**. La VM passe à l'état « En cours d'exécution » en 30 à 60 secondes ;
   le script de démarrage met encore 1 à 2 minutes à installer nginx.

Équivalent `gcloud` :

```bash
gcloud compute instances create vm-tp1 \
  --zone=europe-west1-b \
  --machine-type=e2-small \
  --image-family=debian-12 --image-project=debian-cloud \
  --boot-disk-size=10GB --boot-disk-type=pd-balanced \
  --tags=http-server \
  --labels=env=formation \
  --metadata=startup-script='#!/bin/bash
apt-get update
apt-get install -y nginx
echo "Bonjour depuis $(hostname)" > /var/www/html/index.html'
```

## Réponses aux questions

1. **Zone.** Une VM et son disque sont des **ressources zonales** : ils vivent physiquement
   dans un centre de données donné. Pour résister à la panne d'une zone, on répartit plusieurs
   VM sur plusieurs zones (groupe d'instances régional, TP07).
2. **Coût.** L'estimation affichée correspond à une utilisation 24 h/24 pendant un mois,
   remises automatiques incluses. Passer en `e2-medium` double environ la part CPU/mémoire.
   Le disque est facturé à part, même VM arrêtée.
3. **Trafic HTTP.** La case ajoute l'**étiquette réseau** `http-server` à la VM et, si elle
   n'existe pas encore, crée la règle de pare-feu `default-allow-http`
   (TCP 80 depuis `0.0.0.0/0` vers les VM portant cette étiquette).
4. **Identité.** La VM s'authentifie avec le **compte de service Compute Engine par défaut**
   (`NUMERO-compute@developer.gserviceaccount.com`). En production, on crée un compte de
   service dédié avec uniquement les rôles nécessaires.
5. **Script de démarrage.** Il s'exécute **à chaque démarrage** de la VM (pas seulement au
   premier), en tant que **root**, via le service `google-startup-scripts`.

## Terraform

Le fichier `main.tf` de ce TP crée :

| Ressource Terraform | Objet GCP | Équivalent console |
|---|---|---|
| `google_compute_firewall.allow_http` | Règle `allow-http-tf` | Case « Autoriser le trafic HTTP » |
| `google_compute_instance.vm` | VM `vm-tp1-tf` | Formulaire de création de VM |

Points à remarquer :

- L'étiquette réseau est `nginx-tf` et la règle de pare-feu est déclarée explicitement :
  en Terraform, rien n'est créé implicitement.
- Le bloc `service_account` est nécessaire pour attacher le compte de service par défaut ;
  sans lui, la VM n'aurait aucune identité.
- `access_config {}` vide = IP externe **éphémère**.

Mise en œuvre (Cloud Shell) :

```bash
mkdir -p ~/tf-tp && cd ~/tf-tp
cp ~/savencia/TP01-creation-vm/main.tf .
terraform init
terraform plan  -var="project_id=inow-gcpform-sXX"   # 2 to add
terraform apply -var="project_id=inow-gcpform-sXX"
```
