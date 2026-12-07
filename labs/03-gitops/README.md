# TP 3 · Réconcilier le catalogue avec GitOps

Chez Hopla, un changement manuel a réduit le catalogue à une seule copie. Retrouvez l’état attendu dans Git et remettez le cluster en conformité.

**20 à 25 min visées.** Réutilisez le cluster K3s des deux premiers TP. Faites les commandes depuis la **racine du dépôt**. Si votre Codespace est neuf, suivez la [reprise du TP 2](../02-kubernetes/README.md#reprendre-dans-un-codespace-neuf), puis exécutez `bash labs/02-kubernetes/preparer-image.sh` pour importer l’édition 1 sur les deux nœuds. Vous n’avez besoin d’aucun accès en écriture au dépôt du cours.

```mermaid
flowchart LR
    G["Git demande 3 réplicas"] --> A["Argo CD compare"]
    C["Le cluster demande 1 réplica<br/>après kubectl scale"] --> A
    A --> D["OutOfSync : un écart existe"]
    D -- "Sync" --> R["Argo CD réapplique le manifeste Git"]
    R --> S["Synced : le Deployment demande 3 réplicas"]
```

## 1. Installer Argo CD sur le cluster

```bash
export KUBECONFIG="$PWD/labs/01-terraform/kubeconfig.yaml"
kubectl get nodes
kubectl apply -f gitops/argocd/namespace.yaml
kubectl apply --server-side --force-conflicts -k gitops/argocd
kubectl rollout status -n argocd deployment/argocd-server --timeout=240s
```

- `export` sélectionne le cluster du cours. `get nodes` doit afficher les deux nœuds en `Ready`.
- Le premier `apply` crée l’espace `argocd`. Un **namespace** regroupe et sépare des objets Kubernetes.
- Le second `apply` installe Argo CD. `-k` indique un dossier Kustomize, qui rassemble les manifestes et fixe la version d’Argo CD. `--server-side` confie l’application au serveur, ce qui permet d’installer les définitions de ressources volumineuses. `--force-conflicts` donne à ce manifeste la gestion des champs d’installation qu’il déclare.
- `rollout status` attend le serveur de l’interface dans `argocd`, avec une limite de quatre minutes. Cherchez `deployment "argocd-server" successfully rolled out`.

Pour afficher votre mot de passe initial dans ce terminal :

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
printf '\n'
```

`get secret` lit le mot de passe créé par Argo CD. `jsonpath` extrait le champ `password` et `base64 -d` le décode. Gardez cette valeur dans votre Codespace.

Dans un deuxième terminal à la racine :

```bash
export KUBECONFIG="$PWD/labs/01-terraform/kubeconfig.yaml"
kubectl port-forward -n argocd svc/argocd-server 8443:443
```

Le transfert mène du port local 8443 au port HTTPS 443 d’Argo CD. Ouvrez **Ports › Argo CD** et connectez-vous avec `admin` et le mot de passe précédent. Laissez le transfert tourner pendant le TP.

**Question.** À quel outil avez-vous demandé d’installer Argo CD ?

## 2. Déployer depuis Git

Dans le premier terminal :

```bash
cat labs/03-gitops/application.yaml
kubectl apply -f labs/03-gitops/application.yaml
```

Dans le fichier, lisez `repoURL` (le dépôt du cours), `targetRevision` (la branche `main`), `path` (le dossier à lire) et `destination.namespace` (où déployer). Le dossier suivi contient le même manifeste à trois réplicas qu’au TP 2. La commande `apply` déclare cette application auprès d’Argo CD.

Dans l’interface, ouvrez **hopla-etudiant**. Au départ, **OutOfSync** indique que le catalogue décrit dans Git manque dans le cluster. Cliquez sur **Sync**, puis **Synchronize**. Attendez **Synced**, puis vérifiez :

```bash
kubectl -n hopla-gitops get deployment catalogue
```

`-n hopla-gitops` choisit l’espace du catalogue GitOps. La colonne `READY` doit indiquer `3/3` quand les pods sont prêts.

**Question.** Où Argo CD a-t-il trouvé le nombre de réplicas à déployer ?

## 3. Créer la dérive, puis réconcilier

```bash
kubectl -n hopla-gitops scale deployment catalogue --replicas=1
kubectl -n hopla-gitops get deployment catalogue
```

`scale` change le nombre de réplicas demandé sur le cluster. Après quelques secondes, la colonne `READY` indique `1/1`. Dans Argo CD, cliquez sur **Refresh** si l’état ne s’est pas encore actualisé. Ouvrez **Diff** sur le Deployment. Git demande toujours `replicas: 3` et le cluster demande `replicas: 1`. Cet écart est une **dérive**. L’application affiche **OutOfSync**.

Cliquez sur **Sync**, puis **Synchronize**. Argo CD réapplique ce qui est décrit dans Git :

```bash
kubectl -n hopla-gitops rollout status deployment/catalogue
kubectl -n hopla-gitops get deployment catalogue
```

`rollout status` attend que les copies soient prêtes. Vous retrouvez **Synced** dans l’interface et `3/3` dans le terminal. Cette remise en conformité s’appelle la **réconciliation**.

**Question.** Au TP 2, quel outil remplaçait un pod supprimé ? Ici, quel outil a rétabli le nombre de réplicas ?

## 4. Nettoyer

Si vous faites le bonus, attendez avant cette étape. Arrêtez le transfert avec **Ctrl+C**, puis lancez depuis la racine :

```bash
terraform -chdir=labs/01-terraform destroy
docker ps --filter network=hopla
```

`-chdir` indique à Terraform où se trouvent ses fichiers. `destroy` propose de retirer les ressources du TP 1, y compris les conteneurs qui hébergent le cluster. Lisez le plan puis tapez `yes`. La liste Docker doit être vide sous son en-tête. Arrêtez le Codespace depuis le menu **Codespaces**.

## Si ça bloque

| Problème | À vérifier |
| --- | --- |
| L’application indique une erreur de comparaison | Lisez le message dans l’interface. Le dépôt du cours et le chemin déclaré doivent être accessibles à Argo CD. |
| L’interface ne s’ouvre pas | Vérifiez que le transfert tourne et que le port 8443 dans **Ports** utilise le protocole HTTPS. |
| Le mot de passe n’apparaît pas encore | Attendez que le serveur Argo CD soit prêt, puis relancez la commande de lecture du Secret. |
| Les pods affichent `ImagePullBackOff` | Relancez `bash labs/02-kubernetes/preparer-image.sh` pour préparer l’édition 1 sur les deux nœuds. |

## Bonus · Laisser Argo CD corriger automatiquement

Dans **App Details**, activez la synchronisation automatique et l’option **Self Heal** pour `hopla-etudiant`. Relancez la commande `scale` de l’étape 3. Suivez le retour à trois réplicas avec `kubectl -n hopla-gitops get deployment catalogue -w`. Quittez le suivi avec **Ctrl+C**, puis nettoyez le cluster.

**Question.** Si Hopla veut passer durablement à quatre réplicas, que faut-il changer dans Git ?
