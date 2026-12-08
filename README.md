# INF247 · Reconstruire le catalogue de Hopla Market

Travaux pratiques du cours « Design des infrastructures virtuelles et cloud », CESI Strasbourg, promo MICSI. Julien quitte Hopla Market. L’équipe doit pouvoir reconstruire le catalogue, le maintenir en ligne et savoir quand le cluster s’écarte de ce qui est écrit dans Git.

## Le parcours

| TP | Ce que vous allez faire | Ce que vous allez observer |
| --- | --- | --- |
| [1. Construire le cluster avec Terraform et Ansible](labs/01-terraform/README.md) | Créer un réseau et deux conteneurs, puis y configurer K3s. | Deux nœuds `Ready`. Au deuxième passage, Terraform et Ansible ne changent rien. |
| [2. Déployer le catalogue sur Kubernetes](labs/02-kubernetes/README.md) | Créer un pod, un Deployment et un Service. | Kubernetes remplace un pod supprimé et maintient trois réplicas. |
| [3. Réconcilier le catalogue avec GitOps](labs/03-gitops/README.md) | Installer Argo CD, déployer depuis Git et modifier le cluster à la main. | Argo CD détecte l’écart et rétablit l’état décrit dans Git. |

```mermaid
flowchart LR
    A["Terraform<br/>réseau et conteneurs"] --> B["Ansible<br/>configuration de K3s"]
    B --> C["Kubernetes<br/>pods et Service du catalogue"]
    D["Git<br/>manifeste du catalogue"] --> E["Argo CD<br/>comparaison et synchronisation"]
    E --> C
```

## Préparer votre Codespace

1. Connectez-vous à GitHub avec votre compte personnel, puis ouvrez le dépôt du cours dans Codespaces. Vous pouvez faire les TP directement depuis ce dépôt, sans créer de fork.

   [![Ouvrir dans GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/abdelhamidsbai/inf247-tp)

2. Choisissez la machine à **2 cœurs / 8 Go**, puis cliquez sur **Create codespace**. Tout se fait dans le navigateur.
3. Quand le terminal s’ouvre, placez-vous à la racine du dépôt et lancez :

   ```bash
   bash labs/00-verifier.sh
   ```

   Le script affiche les versions de Terraform, d’Ansible et de `kubectl`, puis `Docker répond`. Il vérifie que vous pourrez créer les conteneurs du cluster.

Faites les trois TP dans le même Codespace. Si vous devez en recréer un, le [début du TP 2](labs/02-kubernetes/README.md#reprendre-dans-un-codespace-neuf) explique comment reconstruire le cluster en une commande. Si Docker ne répond plus, essayez **Codespaces: Rebuild Container**. Si le Codespace reste inutilisable, prévenez le formateur et rejoignez un voisin.

GitHub Free inclut **120 heures-cœur et 15 Go-mois de stockage par mois**. Sur une machine à 2 cœurs, une heure de travail consomme deux heures-cœur, soit jusqu’à 60 heures si votre quota est intact. Arrêtez votre Codespace après la vérification et à la fin de la séance. [Quota Codespaces](https://docs.github.com/fr/billing/concepts/product-billing/github-codespaces)

## Pour le formateur

La [démo GitOps avec GitHub Actions et publication d’image](gitops/demo/README.md) reprend le même catalogue et le même cluster. Le contrôle automatique du dépôt vérifie le provisionnement, l’idempotence, le déploiement et la réconciliation.
