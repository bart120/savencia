# TP09 – Correction

## Console

1. Le réseau `default` est en **mode automatique** : il contient un sous-réseau `/20` dans
   **chaque région** (plages `10.128.0.0/9`), et quatre règles de pare-feu préremplies
   (`default-allow-internal`, `-ssh`, `-rdp`, `-icmp`).
2. **Réseau VPC > Créer un réseau VPC** :
   - Nom `vpc-formation`
   - Mode de création des sous-réseaux : **Personnalisé**
   - **Nouveau sous-réseau** : `subnet-web`, `europe-west1`, `10.10.1.0/24`,
     Accès privé à Google **Activé** > **OK**
   - **Ajouter un sous-réseau** : `subnet-app`, `europe-west9`, `10.10.2.0/24` > **OK**
   - Règles de pare-feu : ne rien cocher
   - Mode de routage dynamique : **Régional**
   - **Créer**
3. **Réseau VPC > Pare-feu > Créer une règle de pare-feu** (deux fois) :
   - `vpc-formation-allow-internal` : réseau `vpc-formation`, Entrée, Autoriser,
     **Toutes les instances du réseau**, plage source `10.10.0.0/16`,
     **Protocoles et ports spécifiés** : cochez TCP, UDP et **Autres** = `icmp`
   - `vpc-formation-allow-ssh-iap` : même réseau, source `35.235.240.0/20`, TCP `22`,
     Journaux **Activé**
4. Routes créées automatiquement :
   - une **route de sous-réseau** par sous-réseau (`10.10.1.0/24`, `10.10.2.0/24`)
   - une **route par défaut** `0.0.0.0/0` vers la **passerelle Internet par défaut**
5. Onglet Pare-feu du réseau : les deux **règles implicites** de priorité 65535
   (refus de tout en entrée, autorisation de tout en sortie) sont signalées.

Équivalent `gcloud` :

```bash
gcloud compute networks create vpc-formation \
  --subnet-mode=custom --bgp-routing-mode=regional

gcloud compute networks subnets create subnet-web \
  --network=vpc-formation --region=europe-west1 \
  --range=10.10.1.0/24 --enable-private-ip-google-access

gcloud compute networks subnets create subnet-app \
  --network=vpc-formation --region=europe-west9 --range=10.10.2.0/24

gcloud compute firewall-rules create vpc-formation-allow-internal \
  --network=vpc-formation --direction=INGRESS --action=ALLOW \
  --rules=tcp,udp,icmp --source-ranges=10.10.0.0/16

gcloud compute firewall-rules create vpc-formation-allow-ssh-iap \
  --network=vpc-formation --direction=INGRESS --action=ALLOW \
  --rules=tcp:22 --source-ranges=35.235.240.0/20 --enable-logging
```

## Réponses aux questions

1. **Portée.** Le VPC est une ressource **globale** ; les sous-réseaux sont **régionaux**.
   Deux VM de `subnet-web` (Belgique) et `subnet-app` (Paris) communiquent en IP privée,
   sans VPN ni configuration supplémentaire.
2. **Mode personnalisé.** On choisit les régions et les plages : pas de sous-réseau inutile
   dans 40 régions, et pas de chevauchement avec le plan d'adressage de l'entreprise
   (sites, autres clouds), indispensable avant de raccorder un VPN, un Interconnect ou un
   appairage. Un réseau automatique peut être converti en personnalisé (pas l'inverse).
3. **`35.235.240.0/20`.** C'est la plage d'**Identity-Aware Proxy** (IAP) pour le transfert
   TCP. Ouvrir SSH à cette seule plage permet de se connecter à des VM **sans IP externe**,
   le contrôle d'accès étant fait par IAM.
4. **Règles implicites.** Refus de tout le trafic **entrant** et autorisation de tout le
   trafic **sortant**, priorité 65535 (la plus faible). Elles ne figurent pas dans la liste
   des règles et ne peuvent pas être supprimées, seulement « masquées » par des règles de
   priorité plus forte.
5. **Accès privé à Google.** Les VM **sans IP externe** de ce sous-réseau peuvent joindre
   les API Google (Cloud Storage, BigQuery, Artifact Registry…) sans passer par Internet.
   Cela ne donne pas accès au reste d'Internet (voir TP10).
6. **Plage d'un sous-réseau.** On peut l'**agrandir** (passer de `/24` à `/23`, par exemple)
   sans interruption, mais **pas la réduire**. D'où l'intérêt de bien dimensionner.

## Terraform

`main.tf` ouvre une **nouvelle série cumulative** (TP09 à TP15), dans le dossier
`~/tf-infra` :

| Ressource | Objet GCP |
|---|---|
| `google_compute_network.vpc` | Réseau `vpc-formation-tf`, mode personnalisé |
| `google_compute_subnetwork.web` | `subnet-web-tf`, `europe-west1`, `10.10.1.0/24`, accès privé à Google |
| `google_compute_subnetwork.app` | `subnet-app-tf`, `europe-west9`, `10.10.2.0/24` |
| `google_compute_firewall.allow_internal` | Trafic interne au VPC |
| `google_compute_firewall.allow_ssh_iap` | SSH depuis IAP, journalisé (`log_config`) |

```bash
mkdir -p ~/tf-infra && cd ~/tf-infra
cp ~/savencia/TP09-vpc-sous-reseaux/main.tf .
terraform init
terraform plan  -var="project_id=inow-gcpform-sXX"   # 5 to add
terraform apply -var="project_id=inow-gcpform-sXX"
```

Les plages IP sont identiques à celles du réseau créé dans la console : ce n'est pas un
problème, car ce sont deux VPC distincts (un chevauchement n'est gênant que si on les
relie, par appairage ou VPN).
