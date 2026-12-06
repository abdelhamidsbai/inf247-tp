# TP 1 · Reconstruire le catalogue de Hopla avec Terraform

Julien part en mars. Vous écrivez de quoi relancer le catalogue de Hopla dans Docker.

**60 min** · 15 min de démo, 35 min en autonomie, 10 min de débrief après la pause.

## 1. Lire le code

Depuis la racine du dépôt :

```bash
cd labs/01-terraform
cat main.tf variables.tf terraform.tfvars
```

Repérez l'image nginx, le conteneur `hopla-catalogue` et le port choisi. Où changeriez-vous le port sans toucher à la ressource ?

## 2. Mettre le catalogue en ligne

```bash
terraform init
terraform plan
terraform apply
curl -fsS localhost:8080
terraform plan
```

Le premier plan annonce une image et un conteneur à créer. Lisez aussi le plan d'`apply` avant de répondre `yes`. Vous devez retrouver « Le catalogue Hopla Market » dans le HTML. Ouvrez si vous voulez **Ports › Catalogue Hopla** dans Codespaces. Le dernier plan affiche `No changes` : c'est l'idempotence. Qu'est-ce qui pourrait faire changer le plan suivant ?

## 3. Prévoir un changement de port

Dans `terraform.tfvars`, remplacez `8080` par `8081`, enregistrez puis lancez :

```bash
terraform plan
```

Repérez le remplacement du conteneur (`-/+`). Quel élément Terraform doit-il remplacer, et pourquoi ? Remettez `8080` avant de continuer. Gardez cette étape au stade du plan.

## 4. Voir la dérive

```bash
docker rm -f hopla-catalogue
terraform plan
```

Terraform propose de recréer le conteneur. Le code est resté identique. D'où vient l'écart ?

## 5. Nettoyer

```bash
terraform destroy
docker ps --filter name=hopla-catalogue
```

Lisez le plan de destruction, puis confirmez. La liste ne doit plus contenir le conteneur. Qu'est-ce que le state permet à Terraform de retrouver ? Il peut contenir des secrets, gardez-le hors de Git.

## Si ça bloque

- **Docker ne répond pas** : vérifiez `docker info`. Si le serveur est indisponible après **Codespaces: Rebuild Container**, passez en binôme.
- **Port 8080 déjà pris** : lancez `docker ps` pour voir ce qui l'utilise. Si c'est un autre exercice, arrêtez-le ou choisissez un autre port dans `terraform.tfvars` et utilisez ce port pour le test.
- **Le plan n'est pas celui attendu** : vérifiez que vous êtes dans `labs/01-terraform`, que le fichier est enregistré et que vous avez remis le port à 8080 avant l'étape 4.

## Bonus

[Créer un bucket S3 en local avec Terraform](bonus-s3/README.md).
