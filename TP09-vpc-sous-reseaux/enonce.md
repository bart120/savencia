# TP09 – VPC personnalisé et sous-réseaux

## Objectifs

- Créer un réseau VPC en mode personnalisé
- Créer des sous-réseaux dans deux régions
- Écrire des règles de pare-feu, dont une journalisée
- Lire les routes et les règles implicites

## Prérequis

- Accès à votre projet `inow-gcpform-sXX`

## Consignes

1. Dans **Réseau VPC > Réseaux VPC**, observez le réseau `default` : combien de sous-réseaux
   contient-il, et dans quelles régions ?

2. Créez un nouveau réseau VPC :

   | Paramètre | Valeur |
   |---|---|
   | Nom | `vpc-formation` |
   | Mode de création des sous-réseaux | Personnalisé |
   | Mode de routage dynamique | Régional |

   Avec deux sous-réseaux :

   | Nom | Région | Plage IPv4 | Accès privé à Google |
   |---|---|---|---|
   | `subnet-web` | `europe-west1` | `10.10.1.0/24` | Activé |
   | `subnet-app` | `europe-west9` | `10.10.2.0/24` | Désactivé |

   Ne cochez **aucune** des règles de pare-feu proposées par l'assistant.

3. Dans **Réseau VPC > Pare-feu**, créez deux règles sur `vpc-formation` :

   | Nom | Sens / action | Cibles | Source | Protocoles et ports | Journaux |
   |---|---|---|---|---|---|
   | `vpc-formation-allow-internal` | Entrée / Autoriser | Toutes les instances du réseau | `10.10.0.0/16` | TCP, UDP, ICMP (tous ports) | Désactivés |
   | `vpc-formation-allow-ssh-iap` | Entrée / Autoriser | Toutes les instances du réseau | `35.235.240.0/20` | TCP 22 | **Activés** |

4. Dans **Réseau VPC > Routes**, filtrez sur `vpc-formation` et observez les routes créées
   automatiquement.

5. Ouvrez la page du réseau `vpc-formation`, onglet **Pare-feu** : quelles règles s'appliquent
   en plus des deux que vous avez créées ?

## Questions

1. Un VPC est-il régional ou global ? Et un sous-réseau ?
2. Pourquoi préférer le mode personnalisé au mode automatique en entreprise ?
3. À quoi correspond la plage `35.235.240.0/20` ?
4. Quelles sont les deux règles implicites d'un VPC ? Apparaissent-elles dans la liste ?
5. Que permet l'**accès privé à Google** sur `subnet-web` ?
6. Peut-on agrandir la plage d'un sous-réseau après sa création ? La réduire ?
