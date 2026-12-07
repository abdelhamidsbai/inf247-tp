# TP 1 · Construire le cluster de Hopla avec Terraform et Ansible

Julien quitte Hopla. Vous préparez un cluster que l’équipe pourra reconstruire à partir du dépôt.

**60 min au total** · 15 min de démonstration, 35 min en autonomie, 10 min de débrief. Faites les commandes dans le terminal du Codespace.

```mermaid
flowchart LR
    TF["Terraform crée le réseau Docker hopla"] --> S["Conteneur hopla-server"]
    TF --> A["Conteneur hopla-agent"]
    TF --> I["inventory.ini"]
    I --> AN["Ansible configure K3s"]
    AN --> S
    AN --> A
    A -- "rejoint le serveur" --> S
    K["kubectl dans le Codespace"] -- "API sur localhost:6443" --> S
```

## 1. Lire le code

**Pourquoi.** Identifiez ce que Terraform va créer avant d’ouvrir le chantier.

```bash
cd labs/01-terraform
cat main.tf variables.tf terraform.tfvars
```

`cd` vous place dans le dossier du TP. `cat` affiche les fichiers dans l’ordre.

| Fichier | Ce que vous y trouverez |
| --- | --- |
| `main.tf` | Le réseau, l’image K3s, les deux conteneurs et l’inventaire. |
| `variables.tf` | Les réglages que le code accepte. |
| `terraform.tfvars` | Le tag de K3s et le port de l’API utilisés ici. |

Le serveur héberge l’API Kubernetes. L’agent rejoint le serveur et peut exécuter des pods. Chaque nœud est un conteneur Docker sur le même Codespace.

**Question.** Quel conteneur publie le port 6443 pour `kubectl` ?

## 2. Lire le plan avant de construire

```bash
terraform init
terraform plan
```

- `init` télécharge les providers Docker et Local. Ils permettent à Terraform de piloter Docker et d’écrire l’inventaire.
- `plan` compare le code à la situation actuelle et annonce les changements. Sur un Codespace neuf, cherchez ces deux lignes :

```text
Terraform has been successfully initialized!
Plan: 5 to add, 0 to change, 0 to destroy.
```

Lisez le résumé du plan avant les détails. Les cinq créations sont le réseau, l’image, les deux conteneurs et le fichier d’inventaire. `+` signifie créer, `~` modifier, `-` détruire et `-/+` remplacer. `(known after apply)` indique une valeur connue seulement après la création.

**Question.** À ce stade, le conteneur `hopla-server` existe-t-il déjà ?

## 3. Construire et vérifier l’idempotence de Terraform

```bash
terraform apply
docker ps --filter network=hopla
docker network inspect hopla
terraform plan
```

`apply` présente le plan et attend votre accord. Relisez-le, puis tapez `yes`. `docker ps` liste les deux conteneurs en marche sur `hopla`. `docker network inspect` montre les conteneurs attachés au réseau et leurs adresses IP.

```text
Apply complete! Resources: 5 added, 0 changed, 0 destroyed.
No changes. Your infrastructure matches the configuration.
```

`Apply complete!` confirme la création. Au deuxième plan, `No changes` montre l’**idempotence** : le même code ne demande plus de modification une fois le résultat obtenu. À ce stade, les deux conteneurs attendent leur configuration K3s. Ils peuvent être `Up` dans Docker sans que l’API Kubernetes soit prête.

Le fichier `terraform.tfstate` permet à Terraform de retrouver les ressources qu’il gère. Il peut contenir des secrets et reste hors de Git.

**Question.** Que prouve `No changes` ? Que reste-t-il à vérifier ?

## 4. Configurer K3s avec Ansible

```bash
cat inventory.ini
ansible-playbook -i inventory.ini playbook.yml
```

Terraform a produit `inventory.ini`. Les groupes `server` et `agent` contiennent chacun un nœud. `ansible_connection=community.docker.docker` indique comment Ansible entre dans les conteneurs.

`ansible-playbook` lit les tâches de `playbook.yml`. `-i` désigne l’inventaire. Ansible configure et lance le serveur, puis utilise son jeton pour rattacher l’agent. Il récupère aussi `kubeconfig.yaml`, qui contient les informations d’accès de `kubectl`.

Dans `PLAY RECAP`, cherchez une ligne par nœud. Voici un extrait du premier passage :

```text
hopla-agent  : ok=4  changed=3  unreachable=0  failed=0  …
hopla-server : ok=8  changed=4  unreachable=0  failed=0  …
```

| Compteur | Résultat attendu au premier passage |
| --- | --- |
| `ok` | Des tâches ont réussi. |
| `changed` | Au moins une tâche a modifié chaque nœud. |
| `unreachable`, `failed` | Les deux restent à zéro. |

**Question.** D’où Ansible tient-il le nom du conteneur à configurer ?

## 5. Vérifier le cluster et l’idempotence d’Ansible

```bash
export KUBECONFIG="$PWD/kubeconfig.yaml"
kubectl get nodes -o wide
ansible-playbook -i inventory.ini playbook.yml
```

`export` indique à `kubectl` quel cluster joindre dans ce terminal. `get nodes` liste les nœuds. `-o wide` ajoute des colonnes, dont `INTERNAL-IP`. Repérez d’abord `NAME` et `STATUS` :

```text
NAME           STATUS   ROLES
hopla-agent    Ready    <none>
hopla-server   Ready    control-plane
```

`<none>` signifie que l’agent n’a pas d’étiquette de rôle particulière. Il peut héberger des pods. Dans le récapitulatif du second passage Ansible, les deux nœuds doivent afficher `changed=0` et `failed=0`. La configuration demandée est déjà en place, donc K3s n’est pas redémarré.

```text
hopla-agent  : ok=4  changed=0  unreachable=0  failed=0  …
hopla-server : ok=8  changed=0  unreachable=0  failed=0  …
```

Les adresses `INTERNAL-IP` sont celles des nœuds sur le réseau Docker. K3s configure aussi un réseau pour les pods. Dans le TP suivant, `kubectl get pods -o wide` vous permettra de voir l’adresse d’un pod et le nœud qui l’héberge.

**Question.** Si le cluster est inaccessible, quel résultat vous renseigne le mieux : `terraform plan` ou `kubectl get nodes` ?

**Gardez le cluster pour le TP 2.** Le nettoyage est à la fin du TP 3.

## Si ça bloque

| Problème | À vérifier |
| --- | --- |
| Terraform ne trouve pas les fichiers | Vous devez être dans `labs/01-terraform`. |
| Docker ne répond pas | Relancez `bash labs/00-verifier.sh` depuis la racine. Si nécessaire, utilisez **Codespaces: Rebuild Container** ou travaillez en binôme. |
| Ansible ne trouve pas `inventory.ini` | Relancez `terraform apply` dans le dossier du TP. |
| Un nœud n’apparaît pas | Lisez `docker logs --tail 30 hopla-server` ou `docker logs --tail 30 hopla-agent`. Ces commandes montrent les 30 dernières lignes du journal. |
| `kubectl` cherche une autre API | Vérifiez `KUBECONFIG` avec `printf '%s\n' "$KUBECONFIG"` et refaites l’`export` dans ce terminal. |
