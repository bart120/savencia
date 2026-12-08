# TP10 – Correction

## Console

1. **Compute Engine > Instances de VM > Créer une instance** :
   - Nom `vm-prive`, zone `europe-west1-b`, type `e2-small`
   - Disque de démarrage : Debian 12, 10 Go, disque persistant équilibré
   - **Mise en réseau > Interfaces réseau** : modifiez l'interface `default` :
     réseau `vpc-formation`, sous-réseau `subnet-web`, adresse IPv4 externe **Aucune**
   - **Créer**
2. Bouton **SSH** : la console détecte l'absence d'IP externe et passe par un
   **tunnel IAP**. Si un rôle manque : **IAM > Accorder l'accès**, votre compte,
   rôle **Utilisateur de tunnels sécurisés par IAP**.
3. Résultats :
   - `deb.debian.org` : **délai dépassé**, aucune route de sortie vers Internet
   - `storage.googleapis.com` : **réponse HTTP**, grâce à l'accès privé à Google
4. **Services réseau > Cloud NAT > Commencer** :
   - Nom `nat-eu`, type **Publique**
   - Réseau `vpc-formation`, région `europe-west1`
   - Cloud Router : **Créer un routeur** > nom `router-eu` > **Créer**
   - Mappage NAT source : **Personnalisé** > sous-réseau `subnet-web`, toutes les plages
   - Adresses IP NAT : **Automatique**
   - Journalisation : **Traductions et erreurs**
   - **Créer**
5. `apt-get` fonctionne. `curl ifconfig.me` affiche l'**adresse externe de la NAT**, et non
   celle d'une VM (qui n'en a pas).
6. **Réseau VPC > Adresses IP** : l'adresse interne `10.10.1.x` de `vm-prive`, et une adresse
   externe **éphémère** utilisée par `nat-eu`.

Équivalent `gcloud` :

```bash
gcloud compute instances create vm-prive \
  --zone=europe-west1-b --machine-type=e2-small \
  --image-family=debian-12 --image-project=debian-cloud \
  --boot-disk-size=10GB --boot-disk-type=pd-balanced \
  --subnet=subnet-web --no-address

gcloud compute ssh vm-prive --zone=europe-west1-b --tunnel-through-iap

gcloud compute routers create router-eu \
  --network=vpc-formation --region=europe-west1

gcloud compute routers nats create nat-eu \
  --router=router-eu --region=europe-west1 \
  --auto-allocate-nat-external-ips \
  --nat-custom-subnet-ip-ranges=subnet-web \
  --enable-logging --log-filter=ALL
```

## Réponses aux questions

1. **Accès privé à Google.** Les API Google sont joignables sans IP externe grâce à l'option
   activée sur `subnet-web` au TP09. Le reste d'Internet ne l'est pas.
2. **Entrant.** Non. Cloud NAT ne traduit que les connexions **sortantes** initiées par la
   VM, et les réponses à ces connexions. Pour publier un service, on utilise un équilibreur
   de charge (TP11).
3. **Autre région.** Non. Cloud NAT est **régional** et ne couvre ici que `subnet-web`.
   Il faudrait un routeur et une passerelle NAT dans `europe-west9`.
4. **Pas d'IP externe.** Surface d'attaque réduite (aucun port exposé, aucun scan),
   administration par IAP avec contrôle IAM et journaux d'audit, sortie Internet maîtrisée
   via la NAT. Une politique d'organisation (`compute.vmExternalIpAccess`) permet même de
   l'imposer.
5. **Éphémère ou statique.** Une adresse éphémère change à l'arrêt/démarrage de la VM ;
   une statique est réservée jusqu'à sa libération. Une adresse statique **réservée mais
   non attachée** est facturée : il faut la libérer après usage.

## Terraform

`main.tf` reprend le TP09 et ajoute :

| Ressource | Objet GCP |
|---|---|
| `google_project_service.iap` | Active l'API Cloud IAP |
| `google_compute_router.router` | Cloud Router `router-eu-tf` |
| `google_compute_router_nat.nat` | Passerelle `nat-eu-tf` pour `subnet-web-tf`, journalisée |
| `google_compute_instance.vm_prive` | VM `vm-prive-tf`, sans bloc `access_config` (donc sans IP externe) |

La VM installe nginx et l'Ops Agent (utilisé au TP14) par un script de démarrage. Elle
dépend explicitement de la NAT (`depends_on`) : sans elle, le script ne pourrait pas
télécharger les paquets.

```bash
cp ~/savencia/TP10-vm-privee-cloud-nat/main.tf ~/tf-infra/
cd ~/tf-infra
terraform plan  -var="project_id=inow-gcpform-sXX"   # 4 to add
terraform apply -var="project_id=inow-gcpform-sXX"
terraform output ssh_vm_prive
```
