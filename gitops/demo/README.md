# Démo formateur · Du commit à la réconciliation

**Suite de la séance INF247 · 5 minutes, installation préparée avant la démo.**

```mermaid
flowchart LR
    A["Une ligne du catalogue change"] -- "git push" --> B["GitHub Actions construit l’image"]
    B --> C["GHCR reçoit le tag git-SHA"]
    B -- "met le tag à jour" --> D["Manifeste dans Git"]
    D --> E["Argo CD synchronise"]
    C --> F["Kubernetes déploie la nouvelle image"]
    E --> F
    G["Modification manuelle : 1 réplica"] --> E
    E -- "Self Heal" --> H["Retour à 3 réplicas"]
```

## Préparer la démo

1. Sur `main`, vérifiez que le workflow **Publier le catalogue de démo** peut écrire dans le dépôt et dans GitHub Packages. S’il n’a encore rien publié, lancez-le une fois manuellement depuis **Actions**. Attendez la publication de l’image et le commit automatique sur `main`.
2. Dans **Packages › catalogue › Package settings**, rendez public le paquet de démo et vérifiez qu’il est relié au dépôt du cours. Les nœuds doivent pouvoir télécharger l’image sans compte. Vérifiez le tag publié dans [workload/kustomization.yaml](workload/kustomization.yaml). Le tag initial `1` utilise l’image du TP importée localement.
3. Dans un Codespace réservé à la démo, construisez le cluster du TP 1. Une machine de **4 cœurs / 16 Go** est recommandée pour la démo afin de garder de la marge pendant les téléchargements et le rollout. Ce dimensionnement n’est pas requis pour les exercices étudiants. Suivez [l’installation d’Argo CD et le transfert HTTPS](../../labs/03-gitops/README.md#1-installer-argo-cd-sur-le-cluster).
4. Depuis la racine du dépôt, déclarez l’application de démo et ouvrez le catalogue :

   ```bash
   export KUBECONFIG="$PWD/labs/01-terraform/kubeconfig.yaml"
   kubectl apply -f gitops/demo/application.yaml
   kubectl rollout status -n hopla-demo deployment/catalogue --timeout=120s
   kubectl port-forward -n hopla-demo service/catalogue 8080:80
   ```

   Si le Deployment n’existe pas encore, attendez que l’Application `hopla-demo` soit **Synced**, puis relancez `rollout status`. Gardez le transfert vers le catalogue dans un terminal séparé. Les trois copies doivent être prêtes.

## En séance

1. Dans votre checkout de `main`, exécutez `git pull --ff-only`, changez un titre visible dans `app/index.html`, puis commitez et poussez. Montrez les étapes **build**, **push GHCR** et **mise à jour du manifeste** depuis Actions. Le workflow vise une à deux minutes sur un runner disponible. Chronométrez une répétition et gardez un commit prêt à montrer si le runner est en file d’attente.
2. Dans Argo CD, ouvrez **hopla-demo**. Argo CD surveille le chemin `gitops/demo/workload`. Montrez le nouveau tag, puis rechargez le catalogue. Si le transfert s’est arrêté pendant le remplacement des pods, relancez-le. Utilisez **Refresh** si vous souhaitez afficher le dernier commit tout de suite.
3. Passez manuellement à un réplica :

   ```bash
   kubectl -n hopla-demo scale deployment catalogue --replicas=1
   kubectl -n hopla-demo get deployment catalogue -w
   ```

   Suivez le retour à `3/3`. `selfHeal: true` fait réappliquer l’état écrit dans Git dès qu’Argo CD constate l’écart.

Le workflow ne se déclenche sur un push que si `app/` change. Son commit automatique ne modifie que le tag du manifeste et utilise le `GITHUB_TOKEN` de GitHub Actions. [Déclenchement des workflows GitHub Actions](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/trigger-a-workflow)

Après la démo, arrêtez les transferts, puis exécutez `terraform -chdir=labs/01-terraform destroy` et arrêtez le Codespace.
