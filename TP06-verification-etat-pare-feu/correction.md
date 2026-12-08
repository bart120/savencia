# TP06 – Correction

## Console

1. **Compute Engine > Health checks > Create a health check** :
   - Name `hc-http`, Scope **Global**
   - Protocol **HTTP**, Port **80**, Request path **/**
   - Check interval **10 s**, Timeout **5 s**
   - Healthy threshold **2**, Unhealthy threshold **3**
   - **Create**
2. **VPC network > Firewall > Create firewall rule** :
   - Name `allow-health-check`, Network `default`
   - Direction of traffic **Ingress**, Action on match **Allow**
   - Targets **Specified target tags** : `http-server`
   - Source filter **IPv4 ranges** : `35.191.0.0/16`, `130.211.0.0/22`
   - **Specified protocols and ports** : TCP `80`
3. **Logs** : **On**. Les journaux de pare-feu se consultent dans Logs Explorer.
   Ils sont facturés au volume : à n'activer que lorsque c'est utile.
4. **Create**.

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
