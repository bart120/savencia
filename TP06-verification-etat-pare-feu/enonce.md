# TP06 – Vérification d'état et pare-feu

## Objectifs

- Créer une vérification d'état (health check) HTTP
- Autoriser les sondes Google à joindre les VM

## Prérequis

- TP05 terminé : le modèle `tpl-nginx-v1` existe

> Les libellés de la console sont indiqués en anglais.

## Consignes

1. Dans **Compute Engine > Health checks**, cliquez sur **Create a health check** :

   | Champ | Valeur |
   |---|---|
   | Name | `hc-http` |
   | Scope | Global |
   | Protocol / Port | HTTP / 80 |
   | Request path | `/` |
   | Check interval / Timeout | 10 s / 5 s |
   | Healthy threshold / Unhealthy threshold | 2 / 3 |

2. Dans **VPC network > Firewall**, cliquez sur **Create firewall rule** :

   | Champ | Valeur |
   |---|---|
   | Name | `allow-health-check` |
   | Network | `default` |
   | Direction of traffic / Action on match | Ingress / Allow |
   | Targets | Specified target tags : `http-server` |
   | Source IPv4 ranges | `35.191.0.0/16` et `130.211.0.0/22` |
   | Protocols and ports | Specified protocols and ports : TCP 80 |

3. Activez **Logs** (journalisation) sur la règle et observez les options proposées.

## Questions

1. À quoi correspondent les plages `35.191.0.0/16` et `130.211.0.0/22` ?
2. Que se passera-t-il au TP suivant si cette règle n'existe pas ?
3. Pourquoi cibler une étiquette réseau plutôt que toutes les instances du réseau ?
4. Que signifient les seuils « sain » (healthy) et « non sain » (unhealthy) ?
