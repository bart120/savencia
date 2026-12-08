# TP11 – Équilibreur de charge d'application externe

## Objectifs

- Publier sur Internet un service hébergé par des VM **sans IP externe**
- Construire un équilibreur de charge d'application externe global, brique par brique
- Réserver une adresse IP externe statique globale

## Prérequis

- TP10 terminé : la passerelle `nat-eu` existe (les VM en ont besoin pour installer nginx)

## Consignes

1. **Pare-feu.** Sur `vpc-formation`, créez la règle `vpc-formation-allow-health-check` :
   entrée, autoriser, tag cible `web`, sources `35.191.0.0/16` et `130.211.0.0/22`,
   TCP 80, journaux **activés**.

2. **Modèle d'instance** `tpl-web-v1` :

   | Paramètre | Valeur |
   |---|---|
   | Emplacement | Régional, `europe-west1` |
   | Type de machine | `e2-small` |
   | Disque de démarrage | Debian 12, 10 Go |
   | Réseau / sous-réseau | `vpc-formation` / `subnet-web` |
   | Adresse IPv4 externe | Aucune |
   | Tag réseau | `web` |
   | Script de démarrage | ci-dessous |

   ```bash
   #!/bin/bash
   apt-get update
   apt-get install -y nginx
   echo "Servi par $(hostname)" > /var/www/html/index.html
   ```

3. **Vérification d'état** `hc-web` : globale, HTTP, port 80, chemin `/`.

4. **Groupe d'instances géré** `mig-web` :

   | Paramètre | Valeur |
   |---|---|
   | Modèle | `tpl-web-v1` |
   | Emplacement | Plusieurs zones, `europe-west1` |
   | Autoscaling | Désactivé, **2** instances |
   | Mappage de port | `http` → `80` |
   | Autoréparation | `hc-web`, délai initial 120 s |

5. **Adresse IP.** Dans **Réseau VPC > Adresses IP**, réservez une adresse externe statique
   `ip-lb`, version IPv4, type **Global**.

6. **Équilibreur de charge.** Dans **Services réseau > Équilibrage de charge**, créez un
   **équilibreur de charge d'application** **public**, **global** :

   | Brique | Valeur |
   |---|---|
   | Nom de l'équilibreur | `lb-web` |
   | Frontend | `fe-web`, HTTP, adresse `ip-lb`, port 80 |
   | Service de backend | `be-web`, type Groupe d'instances, groupe `mig-web`, port `80`, vérification `hc-web`, journalisation activée (taux 1) |
   | Règles de routage | Simples (hôte et chemin : tout vers `be-web`) |

7. Une fois les backends sains, ouvrez `http://<ip-lb>` et rechargez plusieurs fois la page.
   Dans Cloud Shell :

   ```bash
   for i in $(seq 1 10); do curl -s http://<ip-lb>; done
   ```

## Questions

1. Quel est le rôle de chacune des briques : règle de transfert, proxy cible, mappage d'URL,
   service de backend ?
2. Pourquoi les VM n'ont-elles pas besoin d'IP externe ?
3. Pourquoi la première ouverture de l'URL échoue-t-elle parfois (erreur 404 ou 502) ?
4. Pourquoi faut-il un mappage de port `http` sur le groupe d'instances ?
5. Quel type d'équilibreur choisir pour : un site HTTPS public ; une API interne ;
   un service TCP non HTTP ?
6. Comment passer en HTTPS ? Où ajouter une protection contre les attaques web ?
