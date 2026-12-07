# TP03 – Cycle de vie d'une VM

## Objectifs

- Arrêter, démarrer, suspendre et réinitialiser une VM
- Changer le type de machine (redimensionnement vertical)
- Agrandir un disque
- Comprendre la différence entre IP externe éphémère et IP statique

## Prérequis

- TP02 terminé : `vm-tp1` répond sur son IP externe

## Consignes

1. Notez l'**IP externe** actuelle de `vm-tp1`.
2. **Arrêtez** la VM. Observez son état et ce qui reste affiché sur sa fiche.
3. Pendant qu'elle est arrêtée, passez-la en **`e2-medium`**.
   Essayez d'abord de le faire VM démarrée : que se passe-t-il ?
4. **Démarrez** la VM. Comparez son IP externe avec celle notée à l'étape 1.
5. Rendez l'IP externe **statique** : **Réseau VPC > Adresses IP**, puis promouvez
   l'adresse éphémère de `vm-tp1` en adresse statique, nommée `ip-vm-tp1`.
6. Arrêtez puis redémarrez la VM : l'IP change-t-elle encore ?
7. Agrandissez le disque de démarrage de `vm-tp1` à **20 Go** (**Compute Engine > Disques**).
   Vérifiez en SSH avec `df -h /`.
8. Testez **Suspendre** puis **Reprendre**, et enfin **Réinitialiser**.

## Questions

1. Que continue-t-on de payer quand une VM est arrêtée ?
2. Pourquoi faut-il arrêter la VM pour changer son type de machine ?
3. Peut-on réduire la taille d'un disque ? Comment faire si on a besoin d'un disque plus petit ?
4. Quelle différence entre **Arrêter**, **Suspendre** et **Réinitialiser** ?
5. Une IP statique non utilisée est-elle gratuite ?
