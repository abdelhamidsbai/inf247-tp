# TP 2 · Déployer le catalogue sur Kubernetes

Le site tombe aux soldes. Vous mettez le catalogue de Hopla sur Kubernetes et regardez le cluster remplacer un pod.

**55 min** · 15 min avec le formateur, puis 40 min en autonomie.

## 1. Créer le cluster et préparer l'image

Depuis la racine du dépôt :

```bash
cd labs/02-kubernetes
k3d cluster create hopla
kubectl config current-context
kubectl get nodes
docker build -t hopla-catalogue:1 ../../app
k3d image import hopla-catalogue:1 -c hopla
```

Le contexte doit être `k3d-hopla`, avec un nœud `Ready`. Faites la suite dans ce contexte. Pourquoi doit-on importer l'image dans k3d après l'avoir construite avec Docker ?

## 2. Déployer et voir la page

```bash
kubectl apply -f catalogue.yaml
kubectl rollout status deployment/catalogue --timeout=90s
kubectl get pods
kubectl get service catalogue
```

Attendez un pod `1/1 Running`. Un **pod** contient un ou plusieurs conteneurs et peut mourir à tout moment. Le **Deployment** maintient le bon nombre de pods. Le **Service** leur donne une adresse stable.

Dans un deuxième terminal, laissez tourner :

```bash
kubectl port-forward service/catalogue 8080:80
```

Ouvrez le port 8080 depuis **Ports**, ou lancez `curl -fsS localhost:8080` dans le premier terminal. Vous voyez « Édition 1 ». Quel objet vous évite de connaître le nom du pod pour ouvrir la page ?

## 3. Passer à trois

```bash
kubectl scale deployment catalogue --replicas=3
kubectl get pods -w
```

Attendez trois pods `1/1 Running`, puis sortez du suivi avec **Ctrl+C**. Quel objet garde en mémoire le nombre demandé ?

## 4. Voir un pod revenir

```bash
kubectl get pods
```

Copiez le nom d'un pod `catalogue-…` à la place de `<nom>` :

```text
kubectl delete pod <nom>
kubectl get pods -w
```

Un nouveau nom apparaît et vous retrouvez trois pods prêts. Sortez du suivi avec **Ctrl+C**. Qu'est-ce que le Deployment a gardé, et qu'est-ce qui a changé ?

## 5. Nettoyer

Si vous voulez faire le bonus, attendez avant de nettoyer. Arrêtez le transfert de port avec **Ctrl+C**, puis lancez :

```bash
k3d cluster delete hopla
k3d cluster list
```

Le cluster `hopla` disparaît de la liste. En fin de séance, arrêtez aussi votre Codespace.

## Si ça bloque

- **Le cluster ne démarre pas** : vérifiez `docker info`. Si `hopla` existe déjà et que vous voulez repartir de zéro, faites `k3d cluster delete hopla` puis relancez l'étape 1.
- **Le pod affiche `ErrImageNeverPull`** : refaites `k3d image import hopla-catalogue:1 -c hopla` et vérifiez le tag.
- **Le port 8080 est pris** : arrêtez le transfert précédent ou nettoyez le TP Terraform. À défaut, utilisez `kubectl port-forward service/catalogue 8081:80` et ouvrez le port 8081.
- **Le terminal du transfert se ferme** : le transfert est attaché à un pod. Relancez-le si ce pod a été remplacé.
- **Le Codespace ne démarre pas** : travaillez en binôme.

## Bonus · Déployer l'édition 2

Gardez trois réplicas. Construisez puis importez la nouvelle image :

```bash
docker build --build-arg CATALOGUE_VERSION=2 -t hopla-catalogue:2 ../../app
k3d image import hopla-catalogue:2 -c hopla
```

Dans un terminal, laissez tourner `kubectl get pods -w`. Dans un autre :

```bash
kubectl set image deployment/catalogue catalogue=hopla-catalogue:2
kubectl rollout status deployment/catalogue --timeout=90s
```

Les pods sont remplacés progressivement. Le Deployment attend qu'un nouveau pod soit prêt avant d'en retirer un ancien. Relancez le transfert du Service et rechargez la page : elle affiche « Édition 2 ». Pourquoi le transfert vers un pod peut-il s'interrompre alors que le Service a encore des pods prêts ? Terminez par l'étape de nettoyage.
