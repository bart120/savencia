# TP11 – Correction

## Console

1. **Réseau VPC > Pare-feu > Créer une règle** : `vpc-formation-allow-health-check`,
   réseau `vpc-formation`, Entrée, Autoriser, **Tags cibles spécifiés** `web`,
   plages `35.191.0.0/16`, `130.211.0.0/22`, TCP `80`, Journaux **Activé**.
2. **Compute Engine > Modèles d'instance > Créer** : nom `tpl-web-v1`, régional
   `europe-west1`, `e2-small`, Debian 12 10 Go. **Options avancées > Mise en réseau** :
   tag `web`, interface `vpc-formation` / `subnet-web`, IP externe **Aucune**.
   **Gestion > Automatisation** : coller le script. **Créer**.
3. **Compute Engine > Vérifications d'état > Créer** : `hc-web`, Global, HTTP, 80, `/`.
4. **Compute Engine > Groupes d'instances > Créer** > **Nouveau groupe d'instances géré
   (sans état)** : `mig-web`, modèle `tpl-web-v1`, **Plusieurs zones** `europe-west1`,
   mode d'autoscaling **Désactivé**, nombre d'instances **2**, autoréparation `hc-web`
   délai 120 s, **Mappage de port** `http` / `80`. **Créer**.
5. **Réseau VPC > Adresses IP > Réserver une adresse statique externe** : `ip-lb`, IPv4,
   **Global**. **Réserver**.
6. **Services réseau > Équilibrage de charge > Créer un équilibreur de charge** :
   - **Équilibreur de charge d'application (HTTP/HTTPS)** > **Public (externe)** >
     **Déploiement global** > **Équilibreur de charge d'application externe global**
   - Nom `lb-web`
   - **Configuration du frontend** : `fe-web`, HTTP, adresse IP `ip-lb`, port 80 > **OK**
   - **Configuration du backend** > **Créer un service de backend** : `be-web`, type
     **Groupe d'instances**, protocole HTTP, port nommé `http`, backend `mig-web`
     (numéro de port 80), vérification d'état `hc-web`, **Journalisation** activée,
     taux d'échantillonnage `1` > **Créer**
   - **Règles de routage** : simples
   - **Créer**
7. La propagation de la configuration prend quelques minutes. Le nom d'hôte affiché
   alterne entre les deux VM.

Équivalent `gcloud` (extrait) :

```bash
gcloud compute addresses create ip-lb --global
gcloud compute backend-services create be-web --global \
  --load-balancing-scheme=EXTERNAL_MANAGED --protocol=HTTP \
  --port-name=http --health-checks=hc-web --enable-logging --logging-sample-rate=1
gcloud compute backend-services add-backend be-web --global \
  --instance-group=mig-web --instance-group-region=europe-west1
gcloud compute url-maps create lb-web --default-service=be-web
gcloud compute target-http-proxies create lb-web-target-proxy --url-map=lb-web
gcloud compute forwarding-rules create fe-web --global \
  --load-balancing-scheme=EXTERNAL_MANAGED --address=ip-lb \
  --target-http-proxy=lb-web-target-proxy --ports=80
```

## Réponses aux questions

1. **Briques.**

   | Brique | Rôle |
   |---|---|
   | Règle de transfert (frontend) | Adresse IP + port d'écoute |
   | Proxy cible | Termine la connexion HTTP(S) ; porte le certificat en HTTPS |
   | Mappage d'URL | Aiguille selon l'hôte et le chemin (`/api` → un backend, `/` → un autre) |
   | Service de backend | Groupe(s) de VM, vérification d'état, répartition, journaux, CDN, Cloud Armor |

2. **Pas d'IP externe.** Les connexions des clients se terminent sur les proxys Google
   (Google Front End), qui ouvrent ensuite des connexions vers les **IP internes** des VM,
   depuis les plages `35.191.0.0/16` et `130.211.0.0/22` autorisées à l'étape 1.
3. **Erreurs au démarrage.** La configuration se propage sur le réseau mondial de Google, et
   les VM doivent être déclarées saines (installation de nginx, puis 2 vérifications
   réussies) avant de recevoir du trafic.
4. **Port nommé.** Le service de backend désigne le port par son **nom** (`http`) ; c'est
   le groupe d'instances qui traduit ce nom en numéro de port.
5. **Choix du type.**

   | Besoin | Équilibreur |
   |---|---|
   | Site HTTPS public | Application externe (global, ou régional pour garder le trafic en Europe) |
   | API interne | Application **interne** (régional, ou inter-régional) |
   | TCP/UDP non HTTP | Réseau **passthrough** (préserve l'IP client) ou **proxy** |

6. **HTTPS et protection.** Ajouter un frontend HTTPS avec un **certificat géré par Google**
   (nécessite un nom DNS pointant vers `ip-lb`) ou importé, et une redirection HTTP → HTTPS.
   **Cloud Armor** (WAF, anti-DDoS, filtrage par pays ou IP) s'attache au service de
   backend. **Cloud CDN** s'y active d'une case à cocher.

## Terraform

`main.tf` reprend le TP10 et ajoute :

| Ressource | Objet GCP |
|---|---|
| `google_compute_firewall.allow_health_check` | Sondes et proxys vers le tag `web-tf`, journalisé |
| `google_compute_instance_template.web` | Modèle `tpl-web-tf-…`, sans IP externe |
| `google_compute_health_check.web` | `hc-web-tf` |
| `google_compute_region_instance_group_manager.web` | `mig-web-tf`, 2 VM, port nommé `http` |
| `google_compute_global_address.lb` | IP statique globale `ip-lb-tf` |
| `google_compute_backend_service.web` | `be-web-tf`, schéma `EXTERNAL_MANAGED`, journalisé |
| `google_compute_url_map.web` | `lb-web-tf` (le « nom » de l'équilibreur dans la console) |
| `google_compute_target_http_proxy.web` | `proxy-web-tf` |
| `google_compute_global_forwarding_rule.web` | `fe-web-tf`, port 80 |

```bash
cp ~/savencia/TP11-equilibreur-de-charge/main.tf ~/tf-infra/
cd ~/tf-infra
terraform plan  -var="project_id=inow-gcpform-sXX"   # 9 to add
terraform apply -var="project_id=inow-gcpform-sXX"
curl -s $(terraform output -raw lb_url)
```

La console montre un « équilibreur de charge » unique ; Terraform fait apparaître les
**cinq ressources** qui le composent réellement.
