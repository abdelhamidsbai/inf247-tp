# Bonus · Créer un bucket S3 en local

Depuis `labs/01-terraform`, ouvrez `bonus-s3`. Le serveur Moto simule S3 dans votre Codespace. Le provider AWS utilise l'adresse locale et des identifiants fictifs. Vous n'avez pas besoin de compte AWS.

```bash
cd bonus-s3
docker run --detach --rm --name hopla-s3 -p 127.0.0.1:5000:5000 motoserver/moto:5.1.5
curl -fsS --retry 12 --retry-all-errors --retry-delay 1 http://127.0.0.1:5000/
terraform init
terraform plan
terraform apply
curl -fsS http://127.0.0.1:5000/
```

Après `apply`, la liste doit contenir `hopla-catalogue-tp`. Que faudrait-il changer pour parler au vrai service S3 ?

Nettoyez dans cet ordre. Terraform a encore besoin du serveur pour supprimer le bucket.

```bash
terraform destroy
docker stop hopla-s3
```
