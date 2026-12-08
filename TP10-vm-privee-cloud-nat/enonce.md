# TP10 – VM privée et Cloud NAT

## Objectifs

- Créer une VM **sans adresse IP externe**
- S'y connecter en SSH via Identity-Aware Proxy (IAP)
- Donner un accès Internet sortant avec Cloud NAT
- Distinguer adresses IP internes, externes, éphémères et statiques

## Prérequis

- TP09 terminé : `vpc-formation`, `subnet-web` et la règle `vpc-formation-allow-ssh-iap` existent

## Consignes

1. Créez une VM :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `vm-prive` |
   | Région / zone | `europe-west1` / `europe-west1-b` |
   | Type de machine | `e2-small` |
   | Disque de démarrage | Debian 12, 10 Go, disque persistant équilibré |
   | Mise en réseau > Interface réseau | Réseau `vpc-formation`, sous-réseau `subnet-web` |
   | Adresse IPv4 interne principale | Éphémère (automatique) |
   | Adresse IPv4 externe | **Aucune** |

2. Connectez-vous en **SSH** depuis la console. Si la connexion est refusée, lisez le message :
   il peut demander d'activer l'API Cloud IAP, ou le rôle
   **Utilisateur de tunnels sécurisés par IAP** (`roles/iap.tunnelResourceAccessor`),
   que vous pouvez vous attribuer dans **IAM**.

3. Dans la VM, testez l'accès à Internet :

   ```bash
   curl -m 5 -I https://deb.debian.org
   curl -m 5 -I https://storage.googleapis.com
   ```

4. Dans **Services réseau > Cloud NAT**, créez une passerelle :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `nat-eu` |
   | Type de passerelle NAT | Publique |
   | Réseau / région | `vpc-formation` / `europe-west1` |
   | Cloud Router | Créer un routeur : `router-eu` |
   | Mappage source | Sous-réseau `subnet-web` (toutes les plages d'adresses) |
   | Adresses IP NAT | Automatiques |
   | Journalisation | Traductions et erreurs |

5. De retour dans la VM, relancez les deux `curl`, puis :

   ```bash
   sudo apt-get update && sudo apt-get install -y nginx
   curl -s ifconfig.me ; echo
   curl -s localhost
   ```

6. Dans **Réseau VPC > Adresses IP**, retrouvez l'adresse interne de `vm-prive` et l'adresse
   externe utilisée par la NAT. Comparez avec le résultat de `curl ifconfig.me`.

## Questions

1. Pourquoi le deuxième `curl` de l'étape 3 fonctionne-t-il alors que le premier échoue ?
2. Peut-on joindre `vm-prive` depuis Internet une fois la NAT créée ?
3. Une VM de `subnet-app` (`europe-west9`) profiterait-elle de cette NAT ?
4. Pourquoi supprimer l'IP externe des VM est-il une bonne pratique ?
5. Quelle différence entre une adresse externe éphémère et statique ? Laquelle est facturée
   quand elle n'est pas utilisée ?
