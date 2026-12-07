# TP 2 · Déployer le catalogue sur Kubernetes

Le catalogue de Hopla tombe aux soldes. Vous allez voir comment Kubernetes remet un pod en service.

**55 min** · 15 min pour le premier déploiement avec le formateur, puis 40 min en autonomie. Lancez les commandes depuis la **racine du dépôt**.

## Reprendre dans un Codespace neuf

Si vous avez encore le cluster du TP 1, passez à l’étape 1. Si vous avez dû recréer votre Codespace, exécutez une seule commande :

```bash
bash labs/02-kubernetes/recreer-cluster.sh
```

Le script lance Terraform avec les fichiers du TP 1, vous montre le plan et demande `yes` si une création est nécessaire. Ansible configure ensuite le serveur et l’agent. Vous devez voir `hopla-server` et `hopla-agent` en `Ready`. Passez à l’étape 1.

## 1. Se connecter au cluster et préparer le catalogue

```bash
export KUBECONFIG="$PWD/labs/01-terraform/kubeconfig.yaml"
kubectl get nodes
bash labs/02-kubernetes/preparer-image.sh
```

`export` choisit le cluster du TP pour ce terminal. `get nodes` confirme que les deux nœuds sont `Ready`. Le script construit l’édition 1 du catalogue avec Docker, puis importe la même image sur chacun des nœuds K3s. Cherchez une ligne `Import de …` par nœud.

**Question.** Pourquoi faut-il préparer l’image sur les deux nœuds ?

## 2. Créer un pod seul

```bash
kubectl run sonde --image=docker.io/library/hopla-catalogue:1
kubectl get pods -o wide
kubectl describe pod sonde
kubectl logs sonde
```

- `run` démarre un pod nommé `sonde`. Un **pod** contient un ou plusieurs conteneurs et peut mourir à tout moment.
- `get pods -o wide` affiche son état et le nœud qui l’héberge. Attendez `1/1 Running`. `1/1` veut dire qu’un conteneur sur un est prêt.
- `describe` montre les détails. Dans `Events`, les messages `Scheduled` et `Started` indiquent le placement et le démarrage.
- `logs` affiche le journal du conteneur. Vous devriez y voir des messages de démarrage de nginx.

```bash
kubectl delete pod sonde
kubectl get pods
```

`delete pod` supprime le pod. `get pods` confirme que `sonde` ne revient pas. Dans un cluster neuf, la commande affiche `No resources found in default namespace.`

**Question.** Quel objet a demandé à Kubernetes de recréer ce pod ?

## 3. Créer un Deployment et un Service

```bash
kubectl create deployment catalogue --image=docker.io/library/hopla-catalogue:1 --port=80
kubectl rollout status deployment/catalogue
kubectl expose deployment catalogue --port=80 --target-port=80
kubectl get deployment,service catalogue
```

- `create deployment` demande une copie du catalogue, avec un conteneur qui écoute sur le port 80. Un **Deployment** maintient le bon nombre de pods.
- `rollout status` attend que le déploiement soit disponible. Cherchez `successfully rolled out`.
- `expose deployment` crée un **Service**, une adresse stable devant les pods. `--port` est le port du Service. `--target-port` est le port de destination dans le pod.
- `get deployment,service` affiche les deux objets. Cherchez `1/1` dans la colonne `READY` du Deployment, puis `ClusterIP` et `80/TCP` pour le Service.

```mermaid
flowchart LR
    B["Navigateur ou curl<br/>port 8080"] -- "port-forward" --> S["Service catalogue<br/>port 80"]
    S --> P["Pod catalogue<br/>nginx sur 80"]
    D["Deployment catalogue"] -- "maintient le nombre de pods" --> P
```

Dans un deuxième terminal, également à la racine du dépôt :

```bash
export KUBECONFIG="$PWD/labs/01-terraform/kubeconfig.yaml"
kubectl port-forward service/catalogue 8080:80
```

`port-forward` ouvre un chemin du port 8080 du Codespace vers le port 80 du Service. Attendez `Forwarding from 127.0.0.1:8080 -> 80`, puis ouvrez **Ports › Catalogue Hopla**. Vous devez voir **Édition 1**. Fermez le transfert avec **Ctrl+C** avant l’exercice suivant.

**Question.** Quel objet garde la même adresse quand le nom d’un pod change ?

## 4. Passer à trois réplicas et observer un remplacement

```bash
kubectl scale deployment catalogue --replicas=3
kubectl get pods -o wide -w
```

`scale` demande trois réplicas, soit trois copies du catalogue. `-w` affiche les changements au fil de l’eau. Attendez trois pods `1/1 Running`. La colonne `NODE` vous dit sur quel nœud tourne chaque pod. Quittez le suivi avec **Ctrl+C**.

Relevez le nom d’un pod `catalogue-…`, puis remplacez `NOM_DU_POD` ci-dessous par ce nom :

```bash
kubectl delete pod NOM_DU_POD
kubectl get pods -w
```

Le Deployment ramène le nombre de pods prêts à trois. Un nom a changé. Sortez du suivi avec **Ctrl+C**.

**Question.** Pourquoi le pod `sonde` est-il resté supprimé alors que ce pod a été remplacé ?

## 5. Retrouver la même configuration dans Git

```bash
cat labs/02-kubernetes/catalogue.yaml
kubectl delete deployment,service catalogue
kubectl apply -f labs/02-kubernetes/catalogue.yaml
kubectl rollout status deployment/catalogue
kubectl get deployment catalogue
```

`cat` affiche le manifeste. Repérez `replicas: 3`, l’image et le sélecteur qui relie le Service aux pods. `delete` retire les deux objets créés à la main. `apply -f` les recrée à partir du fichier. Après le déploiement, cherchez `3/3` dans `READY`.

```mermaid
flowchart LR
    I["Commandes impératives<br/>create, expose, scale"] --> K["API Kubernetes"]
    Y["État souhaité dans le YAML"] -- "kubectl apply" --> K
    K --> C["Deployment et Service"]
```

**Question.** Si un collègue veut savoir combien de réplicas il faut déployer, où peut-il lire cette décision ?

Gardez le cluster pour le TP 3. Le catalogue GitOps sera déployé dans un espace séparé.

## Si ça bloque

| Problème | À vérifier |
| --- | --- |
| Le Codespace a été recréé | Lancez `bash labs/02-kubernetes/recreer-cluster.sh`. |
| `ImagePullBackOff` | Relancez `bash labs/02-kubernetes/preparer-image.sh` et vérifiez que l’image a été importée sur les deux nœuds. |
| Le port 8080 est pris | Arrêtez l’ancien transfert avec **Ctrl+C**, ou transférez `8081:80`. |
| Le transfert se coupe | Il pointe vers un pod. Relancez-le si ce pod a été remplacé. |

## Bonus · Passer à l’édition 2

```bash
bash labs/02-kubernetes/preparer-image.sh 2
kubectl set image deployment/catalogue catalogue=docker.io/library/hopla-catalogue:2
kubectl rollout status deployment/catalogue
```

Le script prépare l’édition 2 sur les deux nœuds. `set image` change l’image du conteneur nommé `catalogue`. `rollout status` suit le remplacement des pods. Le manifeste demande à Kubernetes d’attendre qu’une nouvelle copie soit prête avant d’en retirer une ancienne. Relancez le transfert de port : vous devez voir **Édition 2**.

**Question.** À quoi sert une vérification qui indique qu’un nouveau pod est prêt à recevoir du trafic ?
