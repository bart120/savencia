# TP14 – Cloud Monitoring : métriques, tableau de bord et alertes

## Objectifs

- Explorer les métriques collectées automatiquement
- Installer l'Ops Agent et obtenir les métriques du système invité
- Construire un tableau de bord
- Créer un test de disponibilité et des règles d'alerte, puis les déclencher

## Prérequis

- TP10 terminé (VM `vm-prive`) et TP11 terminé (équilibreur `lb-web`, adresse `ip-lb`)

## Consignes

1. **Explorateur de métriques.** Dans **Monitoring > Explorateur de métriques**, affichez
   la métrique **VM Instance > Instance > CPU utilization**, regroupée par
   `instance_name`. Cherchez ensuite une métrique de **mémoire** : est-elle disponible ?

2. **Ops Agent.** En SSH sur `vm-prive`, vérifiez l'état de l'agent, et installez-le s'il
   est absent :

   ```bash
   sudo systemctl status google-cloud-ops-agent --no-pager
   # si absent :
   curl -sSO https://dl.google.com/cloudagents/add-google-cloud-ops-agent-repo.sh
   sudo bash add-google-cloud-ops-agent-repo.sh --also-install
   ```

   Ouvrez l'onglet **Observabilité** de la VM : quelles nouvelles courbes apparaissent ?

3. **Tableau de bord.** Dans **Monitoring > Tableaux de bord**, créez
   `Formation - infrastructure` avec deux graphiques :
   - utilisation CPU des VM ;
   - nombre de requêtes de l'équilibreur de charge (**Application Load Balancer Rule >
     Request count**).

4. **Test de disponibilité.** Dans **Monitoring > Tests de disponibilité**, créez :

   | Paramètre | Valeur |
   |---|---|
   | Protocole | HTTP |
   | Type de ressource | URL |
   | Nom d'hôte | adresse de `ip-lb` |
   | Chemin | `/` |
   | Fréquence | 1 minute |
   | Titre | `uptime-lb` |
   | Alerte | Créer une règle d'alerte associée |

5. **Alerte CPU.** Dans **Monitoring > Alertes**, créez la règle `CPU élevée` :
   métrique **VM Instance > CPU utilization**, seuil **supérieur à 80 %**, pendant
   **5 minutes**.

   Canal de notification : les comptes de formation n'ont pas de boîte mail. Vous pouvez
   ajouter une adresse personnelle, ou ne mettre aucun canal : les incidents restent
   visibles dans la page **Alertes**.

6. **Déclencher les alertes.**
   - Sur `vm-prive` :
     ```bash
     sudo apt-get install -y stress-ng
     stress-ng --cpu 0 --timeout 600
     ```
   - Dans la page du groupe `mig-web`, passez le nombre d'instances à **0**.

   Observez l'ouverture des incidents dans **Alertes**, puis remettez le groupe à
   **2** instances et laissez les incidents se fermer.

## Questions

1. Quelles métriques sont disponibles sans agent ? Lesquelles nécessitent l'Ops Agent ?
2. Qu'est-ce qu'un **champ d'application des métriques** (metrics scope) ?
3. Pourquoi une alerte attend-elle une durée avant de se déclencher ?
4. Depuis où le test de disponibilité interroge-t-il le site ?
5. Quels canaux de notification existe-t-il en dehors de l'e-mail ?
