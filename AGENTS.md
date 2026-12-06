# Contexte pour ChatGPT : construire le dépôt des TP d'INF247

Tu prends le relais pour une seule mission : construire le dépôt GitHub des travaux pratiques du cours INF247, et le matériel de la démo GitOps. Le reste du cours (diapos, scénario, jeux) est déjà fait et ne doit pas bouger. Ce fichier dit tout ce qui est déjà promis aux étudiants : respecte-le à la lettre, et signale chaque écart que tu juges nécessaire au lieu de le faire en silence.

Si tu travailles dans le dépôt des TP avec Codex ou un agent, copie ce fichier à la racine sous le nom `AGENTS.md`.

## Le cours en bref

- INF247 « Design des infrastructures virtuelles et cloud », CESI Strasbourg, promo MICSI (alternants, profils mélangés : développeurs, infra, réseau, sécurité, débutants). Environ 21 étudiants, en groupes de 3 à 5.
- Formateur : Abdelhamid Sbai, Architecte Cloud et DevSecOps.
- Lundi 7 et mardi 8 décembre 2026. Les TP ont lieu le mardi matin.
- Fil rouge : Hopla Market, PME fictive alsacienne qui vend des produits régionaux en ligne et dans trois boutiques. Julien, l'un des deux admins, part en mars et « la documentation est dans sa tête ». Le site tombe aux soldes. Les TP montrent comment Hopla s'en sort : décrire son infra en code (Terraform), puis faire tourner son catalogue en conteneurs qui se réparent seuls (Kubernetes).
- L'application des TP s'appelle « le catalogue » : une page web simple qui affiche quelques produits de Hopla.

## Contraintes matérielles

- L'école n'a pas de VM et les PC des étudiants sont hétérogènes : tout se fait dans GitHub Codespaces, rien à installer sur les postes.
- Le Codespace doit tourner sur la machine par défaut (2 cœurs, 8 Go). Vérifie le quota gratuit actuel des comptes personnels et rappelle aux étudiants d'arrêter leur Codespace.
- Lundi à 15 h 55, chaque étudiant forke le dépôt, ouvre un Codespace (Code › Codespaces › Create codespace) et vérifie que ces trois commandes répondent : `terraform version`, `k3d version`, `kubectl version --client`. Le devcontainer doit donc fournir Terraform, k3d, kubectl et Docker (Docker-in-Docker), prêts dès l'ouverture.
- Le niveau visé : savoir à quoi servent ces outils et quand les choisir, pas devenir expert. Les TP doivent réussir pour un débutant qui suit le README, et intéresser ceux qui vont vite grâce aux bonus.

## Ce que les diapos annoncent déjà (à respecter)

### TP 1 : « Reconstruire le catalogue de Hopla avec Terraform » (60 min)

Déroulé : 15 min de démonstration par le formateur (les trois premières commandes), puis 35 min en autonomie, puis une pause et un débrief de 10 min.

- Dossier : `labs/01-terraform/`, avec `README.md`, `main.tf`, `variables.tf`, `terraform.tfvars`. Terraform pilote Docker en local (provider Docker), pour que personne n'ait besoin d'un compte cloud.
- Le code montré sur la diapo, à garder tel quel dans l'esprit (noms compris) :

```hcl
resource "docker_container" "catalogue" {
  name  = "hopla-catalogue"
  image = docker_image.nginx.image_id
  ports {
    internal = 80
    external = var.port
  }
}
```

- `var.port` vaut 8080 dans `terraform.tfvars`. Le catalogue doit afficher une vraie page Hopla (pas la page par défaut de nginx) : par exemple un `index.html` du dépôt monté ou copié dans le conteneur. Si tu ajoutes un bloc pour ça, garde les noms ci-dessus.
- Les étapes et les commandes affichées sur la diapo :
  1. Lire `main.tf` et `variables.tf`, sans rien lancer.
  2. `init`, `plan`, `apply` : le catalogue répond sur le port 8080.
  3. Changer le port dans `terraform.tfvars`, relire le plan.
  4. Supprimer le conteneur à la main, puis `plan` : la dérive.
  5. `destroy`, et vérifier qu'il ne reste rien.

```bash
cd labs/01-terraform
terraform init
terraform plan
terraform apply
curl localhost:8080

terraform plan
docker rm -f hopla-catalogue
terraform plan
terraform destroy
```

- Résultats attendus (ce que le formateur vérifie au débrief) : premier plan, des ressources à créer (image et conteneur) ; second plan juste après l'apply, « No changes » (l'idempotence) ; changer le port, le plan remplace le conteneur ; après `docker rm -f`, le plan propose de recréer le conteneur ; après destroy, `docker ps` ne montre plus `hopla-catalogue`.
- Messages du débrief à faire apparaître dans le README : on lit le plan avant de dire « yes », la dérive se voit au plan suivant, le state contient des secrets et ne va jamais dans Git (prévoir le `.gitignore`).
- Bonus annoncé : créer un bucket S3 sur LocalStack, avec le provider AWS. Vérifie d'abord les conditions actuelles de LocalStack (image, besoin d'un jeton ou non, version à épingler). Si le bonus ne peut plus tourner sans compte, propose une alternative et préviens Abdelhamid : la diapo devra changer.

### TP 2 : « Déployer le catalogue sur Kubernetes » (55 min)

Déroulé : le formateur fait le premier déploiement avec eux, puis autonomie.

- Dossier : `labs/02-kubernetes/`, avec `README.md` et `catalogue.yaml` (un Deployment nommé `catalogue` et un Service).
- Les étapes et les commandes affichées sur la diapo :
  1. Créer un cluster avec k3d (`k3d cluster create hopla`).
  2. Déployer le catalogue : `kubectl apply`.
  3. Passer à trois réplicas.
  4. Supprimer un pod, et le regarder revenir (le moment à ne pas rater).
  5. Bonus : changer l'image, sans couper le service.

```bash
k3d cluster create hopla
kubectl apply -f catalogue.yaml
kubectl get pods

kubectl scale deployment \
  catalogue --replicas=3

kubectl delete pod <nom>
kubectl get pods -w
```

- Résultats attendus : `kubectl get pods`, un pod en Running ; après le scale, trois pods ; après le delete, un nouveau pod apparaît en quelques secondes avec un autre nom (le Deployment a corrigé l'écart) ; bonus, `kubectl set image` puis `kubectl rollout status`, les pods sont remplacés un par un.
- Pour que le bonus se voie, il faut deux versions du catalogue visiblement différentes (par exemple une image v1 et une v2 publiées sur GitHub Container Registry en public, ou deux tags d'une image existante avec un contenu différent). Explique dans le README comment voir la page (port-forward, ou port mappé au moment de `k3d cluster create`).
- Vocabulaire déjà donné en cours, à réutiliser tel quel : pod (un ou plusieurs conteneurs, il peut mourir à tout moment), Deployment (maintient le bon nombre de pods), Service (une adresse stable devant les pods).

## La démo GitOps (pour le formateur, mardi vers 14 h 55, 5 minutes)

Le formateur montre la chaîne complète, sans TP étudiant :

1. Il change une ligne du catalogue et pousse. GitHub Actions construit l'image et met à jour le tag dans le manifeste, dans Git.
2. ArgoCD voit le changement et synchronise : la nouvelle version arrive.
3. Il modifie le cluster à la main : `kubectl scale … --replicas=1`.
4. ArgoCD annule la modification : le cluster revient à trois réplicas, comme écrit dans Git.

À fournir : les manifestes (3 réplicas), l'Application ArgoCD avec auto-sync et self-heal, le workflow GitHub Actions (build, push sur GHCR, mise à jour du tag sans boucle de CI), et un script ou un pas-à-pas pour installer ArgoCD sur un cluster de démo et ouvrir son interface. Le build doit tenir en une à deux minutes. Indique la taille de Codespace nécessaire si la démo tourne dans un Codespace (ArgoCD + k3d reste assez léger, mais vérifie).

Plus tard, pas pour lundi : un TP bonus CI et GitOps (`labs/03-gitops`) que les étudiants pourront refaire seuls.

## Organisation attendue du dépôt

Proposition, à ajuster si tu as une meilleure raison :

```
.devcontainer/devcontainer.json   Terraform, k3d, kubectl, Docker-in-Docker, port 8080 transféré
app/                              le catalogue (index.html, Dockerfile) et ses versions
labs/01-terraform/                README.md, main.tf, variables.tf, terraform.tfvars, bonus LocalStack
labs/02-kubernetes/               README.md, catalogue.yaml
gitops/                           manifestes, Application ArgoCD, notes de démo
.github/workflows/                build de l'image ; contrôle du dépôt (terraform fmt et validate, validation des YAML)
README.md                         une page : à quoi sert le dépôt, comment ouvrir le Codespace, les deux TP
```

Le formateur a noté « vérifie la CI du dépôt avant lundi » : le dépôt doit avoir un contrôle automatique qui passe au vert.

## Comment écrire les README

- En français, en vouvoyant les étudiants, comme sur les diapos.
- Court et concret. Pour chaque étape : la commande, ce que vous devez voir, et une question qui fait réfléchir (« Qu'est-ce que Terraform va faire ? »). Pas de paragraphe d'introduction, pas de formules creuses, pas de tirets cadratins, pas d'émojis.
- Relier chaque TP à Hopla en une phrase au début (Julien qui part, le site qui tombe aux soldes), pas plus.
- Une section « Si ça bloque » avec les pannes probables : Codespace qui ne démarre pas (travailler en binôme avec un voisin), Docker absent dans le Codespace, k3d qui ne crée pas le cluster (Docker arrêté, cluster déjà existant : `k3d cluster delete hopla`), port déjà pris.
- Les bonus clairement séparés, à la fin.

## Avant de rendre le travail

- Teste chaque TP de bout en bout dans un Codespace neuf ouvert depuis un fork, sur la machine par défaut, et chronomètre : l'autonomie du TP 1 doit tenir en 35 minutes, le TP 2 en 40.
- Vérifie les versions et la syntaxe actuelles de ce que tu utilises (provider Docker de Terraform, features du devcontainer, k3d, ArgoCD, LocalStack) au lieu de te fier à ta mémoire.
- Rends à Abdelhamid :
  - l'URL du dépôt, à mettre sur la diapo « Avant de partir » (aujourd'hui un texte entre crochets : « [lien du dépôt GitHub du cours] ») ;
  - la liste de tout ce qui diffère de ce fichier (nom de fichier, commande, port, bonus), pour qu'il mette les diapos à jour ;
  - la taille de Codespace conseillée pour la démo GitOps.
