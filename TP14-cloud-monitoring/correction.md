# TP14 – Correction

## Console

1. **Monitoring > Explorateur de métriques** > **Sélectionner une métrique** >
   **VM Instance > Instance > CPU utilization** > **Appliquer**. Regroupement par
   `instance_name`. Sans agent, il n'existe **aucune métrique de mémoire** : l'hyperviseur
   voit le CPU, les disques et le réseau, pas l'intérieur du système invité.
2. `systemctl status` indique `active (exited)` si l'agent est installé (c'est le cas pour
   `vm-prive-tf`, installée par Terraform). Sur `vm-prive`, l'installation prend une minute
   environ. L'onglet **Observabilité** affiche alors la **mémoire**, l'**espace disque**
   utilisé, les **processus**. Les journaux système (`syslog`) remontent aussi dans Logging.
3. **Tableaux de bord > Créer un tableau de bord personnalisé** > nommer >
   **Ajouter un widget** > **Graphique en courbes** > métrique CPU utilization >
   **Appliquer**. Idem avec **Application Load Balancer Rule > Request count**.
4. **Tests de disponibilité > Créer un test de disponibilité** : HTTP, type **URL**,
   nom d'hôte = adresse IP de `ip-lb`, chemin `/`, fréquence **1 minute** > **Continuer** >
   validation de la réponse par défaut > **Continuer** > laisser **Créer une alerte**
   coché > **Continuer** > **Tester** > titre `uptime-lb` > **Créer**.
5. **Alertes > Créer une règle** > métrique **VM Instance > Instance > CPU utilization** >
   **Suivant** > type **Seuil**, **Au-dessus du seuil**, valeur `80` (%), **Options
   avancées** > fenêtre de nouveau test **5 min** > **Suivant** > canal de notification
   (facultatif) > nom `CPU élevée` > **Créer une règle**.
6. Après quelques minutes :
   - incident **CPU élevée** sur `vm-prive` (stress-ng occupe tous les vCPU) ;
   - incident sur le test de disponibilité : l'équilibreur renvoie `502`, plus aucun
     backend.

   L'incident se ferme seul une fois la condition levée.

Équivalent `gcloud` (extrait) :

```bash
gcloud monitoring uptime create uptime-lb \
  --resource-type=uptime-url --resource-labels=host=<ip-lb>,project_id=inow-gcpform-sXX \
  --path=/ --period=1

gcloud compute instance-groups managed resize mig-web --region=europe-west1 --size=0
```

## Réponses aux questions

1. **Avec ou sans agent.** Sans agent : CPU, octets et opérations disque, trafic réseau,
   état de la VM (métriques de l'hyperviseur). Avec l'Ops Agent : mémoire, espace disque
   par système de fichiers, processus, métriques applicatives (nginx, Apache, MySQL…),
   et collecte des journaux.
2. **Champ d'application des métriques.** C'est l'ensemble des projets dont un projet
   « de surveillance » peut voir les métriques. Un seul projet peut ainsi superviser
   plusieurs projets (production, recette…) dans les mêmes tableaux de bord et alertes.
3. **Durée.** Pour éviter les fausses alertes : un pic de CPU de quelques secondes est
   normal, une saturation de 5 minutes ne l'est pas.
4. **Origine des tests.** Depuis des **sondes Google réparties dans le monde** (Amérique,
   Europe, Asie-Pacifique). L'alerte associée se déclenche quand plusieurs régions
   échouent, ce qui écarte un incident local de réseau.
5. **Canaux.** SMS, application mobile Google Cloud, Slack, PagerDuty, **webhooks**
   (Teams, ServiceNow…), **Pub/Sub** pour un traitement automatique.

## Terraform

`main.tf` reprend le TP13 et ajoute :

| Ressource | Objet GCP |
|---|---|
| `variable "alert_email"` | Adresse de notification, facultative |
| `google_monitoring_notification_channel.email` | Créé seulement si `alert_email` est renseigné (`count`) |
| `google_monitoring_uptime_check_config.lb` | Test `uptime-lb-tf` sur l'IP de l'équilibreur |
| `google_monitoring_alert_policy.uptime` | Alerte sur l'échec du test |
| `google_monitoring_alert_policy.cpu` | Alerte CPU > 80 % pendant 5 minutes |
| `google_monitoring_dashboard.infra` | Tableau de bord décrit en JSON |

L'Ops Agent est déjà installé sur `vm-prive-tf` par son script de démarrage (TP10).

```bash
cp ~/savencia/TP14-cloud-monitoring/main.tf ~/tf-infra/
cd ~/tf-infra
terraform plan  -var="project_id=inow-gcpform-sXX"   # 4 to add
terraform apply -var="project_id=inow-gcpform-sXX"
# avec notification par e-mail :
terraform apply -var="project_id=inow-gcpform-sXX" -var="alert_email=prenom.nom@exemple.fr"
```

Astuce : un tableau de bord construit dans la console s'affiche en JSON (éditeur JSON du
tableau de bord) ; ce JSON se colle tel quel dans `dashboard_json`.
