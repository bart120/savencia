# TP08 – Test de charge et auto-réparation

## Objectifs

- Déclencher l'autoscaling en générant de la charge CPU
- Observer la réduction automatique
- Observer l'auto-réparation
- Nettoyer les ressources créées pendant les TP

## Prérequis

- TP07 terminé : `mig-nginx` a une VM à l'état **Healthy**

> Les libellés de la console sont indiqués en anglais.

## Consignes

### Montée en charge

1. Ouvrez l'onglet **Monitoring** de `mig-nginx` dans un onglet du navigateur.
2. En SSH sur la VM du groupe, générez une charge CPU pendant 10 minutes :

   ```bash
   sudo apt-get install -y stress-ng
   stress-ng --cpu 0 --timeout 600
   ```

3. Observez le CPU et le nombre d'instances. Notez au bout de combien de temps
   une 2ᵉ puis une 3ᵉ VM apparaissent, et dans quelles zones.

### Réduction

4. Arrêtez la charge (Ctrl+C). Combien de temps faut-il pour revenir à 1 VM ?

### Auto-réparation

5. En SSH sur une VM du groupe, arrêtez nginx : `sudo systemctl stop nginx`.
   Observez l'état de santé puis le sort de la VM.
6. Supprimez une VM du groupe depuis **VM instances**. Que se passe-t-il ?

### Nettoyage

7. Supprimez le groupe `mig-nginx`.
8. Supprimez `vm-tp1` et libérez l'adresse statique `ip-vm-tp1`.
9. Si vous avez utilisé Terraform : `terraform destroy`.
10. Vérifiez dans **VM instances** qu'il ne reste aucune VM.

## Questions

1. Pourquoi la réduction est-elle beaucoup plus lente que l'augmentation ?
2. Pourquoi la VM supprimée à l'étape 6 revient-elle ?
3. À l'étape 5, la VM était en marche : pourquoi a-t-elle été recréée ?
4. Comment se débarrasser durablement d'une VM d'un groupe géré ?
5. Que coûtent `img-nginx`, `tpl-nginx-v1` et `hc-http` si on les conserve ?
