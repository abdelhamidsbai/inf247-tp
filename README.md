# INF247 · Travaux pratiques Hopla Market

Deux TP du cours « Design des infrastructures virtuelles et cloud », CESI Strasbourg, promo MICSI.

## Avant la séance

1. Sur GitHub, forkez le dépôt avec votre compte personnel.
2. Dans votre fork, choisissez **Code › Codespaces › Create codespace on main**. Prenez la machine à 2 cœurs.
3. Quand le terminal s'ouvre, lancez :

   ```bash
   terraform version
   k3d version
   kubectl version --client
   docker info
   ```

   Les trois outils affichent une version. La commande Docker doit afficher une section `Server` sans erreur.

Si le Codespace ne démarre pas, rejoignez un voisin en binôme et prévenez le formateur. Si seul Docker ne répond pas, essayez **Codespaces: Rebuild Container** depuis la palette de commandes. Si ça bloque encore, passez en binôme.

GitHub Free inclut [120 heures de calcul décomptées avec un multiplicateur de 2 sur une machine à 2 cœurs, et 15 Go-mois de stockage](https://docs.github.com/fr/billing/concepts/product-billing/github-codespaces). Cela donne jusqu'à 60 heures d'utilisation sur cette machine si votre quota est intact. Arrêtez votre Codespace après la vérification, puis à la fin de la séance.

## Mardi

| TP | Ce que vous allez observer |
| --- | --- |
| [1. Reconstruire le catalogue avec Terraform](labs/01-terraform/README.md) | Le plan annonce la création, le remplacement et la dérive. |
| [2. Déployer le catalogue sur Kubernetes](labs/02-kubernetes/README.md) | Le Deployment remet un pod en service quand l'un disparaît. |

Les deux TP se font dans le même Codespace. Le port 8080 sert successivement aux deux TP. Les commandes de nettoyage sont à la fin de chaque fiche.
