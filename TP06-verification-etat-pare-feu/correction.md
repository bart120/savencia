# TP06 – Correction

## Console

1. **Compute Engine > Vérifications d'état > Créer une vérification d'état** :
   - Nom `hc-http`, champ d'application **Global**
   - Protocole **HTTP**, port **80**, chemin **/**
   - Intervalle **10 s**, délai avant expiration **5 s**
   - Seuil sain **2**, seuil non sain **3**
   - **Créer**
2. **Réseau VPC > Pare-feu > Créer une règle de pare-feu** :
   - Nom `allow-health-check`, réseau `default`
   - Sens **Entrée**, action **Autoriser**
   - Cibles **Tags cibles spécifiés** : `http-server`
   - Filtre source **Plages IPv4** : `35.191.0.0/16`, `130.211.0.0/22`
   - **Protocoles et ports spécifiés** : TCP `80`
3. **Journaux** : **Activé**. Les journaux de pare-feu se consultent dans Logs Explorer.
   Ils sont facturés au volume : à n'activer que lorsque c'est utile.
4. **Créer**.

Équivalent `gcloud` :

```bash
gcloud compute health-checks create http hc-http \
  --port=80 --request-path=/ \
  --check-interval=10s --timeout=5s \
  --healthy-threshold=2 --unhealthy-threshold=3

gcloud compute firewall-rules create allow-health-check \
  --network=default --direction=INGRESS --action=ALLOW \
  --rules=tcp:80 \
  --source-ranges=35.191.0.0/16,130.211.0.0/22 \
  --target-tags=http-server \
  --enable-logging
```

## Réponses aux questions

1. **Plages sources.** Ce sont les adresses des **sondes de vérification d'état de Google**
   (et des équilibreurs de charge). Ces deux plages sont à connaître pour l'examen
   Associate Cloud Engineer.
2. **Sans la règle.** Les sondes ne peuvent pas joindre les VM : toutes sont jugées
   **défaillantes** et l'auto-réparation les recrée **en boucle**.
3. **Étiquette réseau.** Pour n'ouvrir le port 80 qu'aux VM qui en ont besoin
   (principe du moindre privilège), et non à toutes les VM du réseau.
4. **Seuils.** Une VM est déclarée **non saine** après **3** échecs consécutifs
   (soit 30 s avec un intervalle de 10 s), et redevient **saine** après **2** succès
   consécutifs. Des seuils trop sensibles provoquent des recréations inutiles.

## Terraform

`main.tf` reprend le TP05 et ajoute :

| Ressource | Objet GCP |
|---|---|
| `google_compute_health_check.hc` | Vérification d'état `hc-http-tf` |
| `google_compute_firewall.allow_health_check` | Règle `allow-health-check-tf`, ciblant l'étiquette `nginx-tf` |

```bash
cp ~/savencia/TP06-verification-etat-pare-feu/main.tf ~/tf-tp/
cd ~/tf-tp
terraform plan  -var="project_id=inow-gcpform-sXX"   # 2 to add
terraform apply -var="project_id=inow-gcpform-sXX"
```
