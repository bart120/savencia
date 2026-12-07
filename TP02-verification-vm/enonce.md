# TP02 – Vérifier la VM

## Objectifs

- Se connecter en SSH à une VM depuis la console
- Vérifier qu'un service tourne et répond
- Retrouver l'adresse IP externe d'une VM
- Consulter la sortie du script de démarrage

## Prérequis

- TP01 terminé : `vm-tp1` est en cours d'exécution

## Consignes

1. Dans **Compute Engine > Instances de VM**, ouvrez une session **SSH** sur `vm-tp1`.
2. Dans la session, vérifiez que nginx est installé et démarré, puis qu'il répond en local.
3. Retrouvez l'**adresse IP externe** de la VM et ouvrez-la dans votre navigateur.
   Vous devez voir la page « Bonjour depuis vm-tp1 ».
4. Retrouvez dans les journaux la sortie du script de démarrage :
   - depuis la VM, en ligne de commande ;
   - depuis la console (**Journalisation** sur la page de la VM, ou Logs Explorer).
5. Si nginx n'est pas installé, trouvez pourquoi dans les journaux, corrigez,
   puis relancez le script de démarrage **sans redémarrer** la VM.

## Questions

1. Sous quel utilisateur Linux êtes-vous connecté ? Qui l'a créé ?
2. Quel est le mot de passe de `root` ? Comment devient-on `root` ?
3. Qu'est-ce qui décide qu'un utilisateur a le droit de se connecter en SSH à la VM ?
4. Où trouver l'IP externe d'une VM ? Que signifie « Aucune » dans cette colonne ?
5. Pourquoi une installation faite à la main en SSH est-elle une mauvaise pratique ?
