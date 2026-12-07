# TP06 – Vérification d'état et pare-feu

## Objectifs

- Créer une vérification d'état (health check) HTTP
- Autoriser les sondes Google à joindre les VM

## Prérequis

- TP05 terminé : le modèle `tpl-nginx-v1` existe

## Consignes

1. Dans **Compute Engine > Vérifications d'état**, créez une vérification :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `hc-http` |
   | Champ d'application | Global |
   | Protocole / port | HTTP / 80 |
   | Chemin de la requête | `/` |
   | Intervalle / délai avant expiration | 10 s / 5 s |
   | Seuil sain / seuil non sain | 2 / 3 |

2. Dans **Réseau VPC > Pare-feu**, créez une règle :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `allow-health-check` |
   | Réseau | `default` |
   | Sens / action | Entrée / Autoriser |
   | Cibles | Tags cibles spécifiés : `http-server` |
   | Plages IPv4 sources | `35.191.0.0/16` et `130.211.0.0/22` |
   | Protocoles et ports | TCP 80 |

3. Activez la **journalisation** de la règle et observez les options proposées.

## Questions

1. À quoi correspondent les plages `35.191.0.0/16` et `130.211.0.0/22` ?
2. Que se passera-t-il au TP suivant si cette règle n'existe pas ?
3. Pourquoi cibler une étiquette réseau plutôt que toutes les instances du réseau ?
4. Que signifient les seuils « sain » et « non sain » ?
