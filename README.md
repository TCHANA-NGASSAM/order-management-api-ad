# order-management-api

Mini projet Spring Boot pour gérer des commandes (Order Management API).

But
----
Fournir une API REST (Spring Boot) pour gérer des commandes, avec :
- stockage PostgreSQL (migrations Flyway)
- conteneurisation Docker (multi-stage)
- déploiement prêt pour AWS (ECR, ECS Fargate, ALB, Aurora) via Terraform + Ansible

Vue d'ensemble des étapes de déploiement
--------------------------------------
1) Test et développement local (Docker Compose)
2) Build et test en CI (GitLab CI)
3) Push image vers AWS ECR (GitLab CI)
4) Provisionnement d'infrastructure via Terraform (staging/production)
5) Déploiement applicatif via Ansible (migrations puis mise à jour ECS)

Exécution locale (PowerShell)
-----------------------------
1) Copier l'exemple d'environnement local :

```powershell
cd c:\Users\EAZYTraining\Downloads\order-api-management\deployments
copy .env.example .env
```

2) Lancer la base Postgres + l'API en local :

```powershell
docker compose -f docker-compose.local.yml up --build
```

3) Vérifier les endpoints :

- API orders : `http://localhost:8080/api/orders`
- Health : `http://localhost:8080/actuator/health`

Build & Tests locaux (Maven)
---------------------------

Depuis la racine du projet :

```powershell
cd c:\Users\EAZYTraining\Downloads\order-api-management
mvn -B clean test
mvn -DskipTests package
```

Tests d'intégration
-------------------
Le projet contient un test d'intégration (`OrderRepositoryIntegrationTest`) utilisant Testcontainers. Ces tests démarrent un conteneur PostgreSQL et nécessitent Docker disponible sur la machine ou runner CI.

Terraform — provisionner l'infrastructure
----------------------------------------
Pré-requis : AWS credentials (IAM) avec droits pour créer VPC, ECR, ECS, RDS/Aurora, IAM, Secrets Manager, ALB, S3/DynamoDB pour le backend Terraform.

1) Initialiser Terraform (exemple staging) :

```powershell
cd c:\Users\EAZYTraining\Downloads\order-api-management\deployments\terraform
terraform init -backend-config="bucket=devops-tfstate-staging" -backend-config="key=inventory-api/staging/terraform.tfstate" -backend-config="region=eu-west-1" -backend-config="dynamodb_table=tfstate-locks"
```

2) Valider la configuration :

```powershell
terraform validate
terraform plan -var-file="staging.tfvars" -out=tfplan-staging
```

3) Appliquer (staging) :

```powershell
terraform apply -auto-approve tfplan-staging
```

Notes :
- Le provider AWS utilise la variable `aws_region` (par défaut `us-east-1`).
- Le module VPC supporte désormais plusieurs AZ et crée une NAT Gateway par AZ si `enable_nat_gateway=true`.

GitLab CI / déploiement automatique
----------------------------------
Le dépôt utilise GitLab CI (`.gitlab-ci.yml`) pour :
- builder l'application (Maven)
- exécuter tests (y compris Testcontainers via DinD)
- build/push de l'image Docker vers ECR
- déployer infra via Terraform (staging auto, prod manuel)
- exécuter playbooks Ansible (migrations puis mise à jour ECS)

Variables CI requises (GitLab CI — Settings > CI/CD > Variables)
----------------------------------------------------------------
- `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` : permissions Terraform/Ansible.
- `AWS_ACCOUNT_ID` : utilisé pour construire `ECR_REGISTRY`.
- `AWS_REGION` : `us-east-1` par défaut.
- `SONAR_URL`, `SONAR_TOKEN` : (optionnel) si vous souhaitez SonarQube.
- `STAGING_ALB_URL`, `PROD_ALB_URL` : outputs fournis par Terraform via artifacts.

Permissions IAM minimales recommandées
------------------------------------
- Terraform: droits sur VPC, EC2, ECR, ECS, IAM (création de rôles), RDS/Aurora, ALB, Secrets Manager, S3 (state), DynamoDB (lock).
- Ansible (CI runner role): `secretsmanager:GetSecretValue`, `ecs:RegisterTaskDefinition`, `ecs:UpdateService`, `ecs:DescribeServices`, `rds:DescribeDBClusters`, etc. (le module IAM a été ajusté pour restreindre l'accès au secret ARN).

Ansible — exécuter les playbooks
--------------------------------
1) Installer les collections requises :

```powershell
cd deployments\ansible
ansible-galaxy collection install -r requirements.yml
```

2) Dry-run (staging) :

```powershell
ansible-playbook site.yml -i inventory/staging.ini -e "@group_vars/staging.yml" --check --diff
```

3) Exécution réelle (staging) :

```powershell
ansible-playbook site.yml -i inventory/staging.ini -e "@group_vars/staging.yml" -e "image_tag=<TAG>"
```

Remarques opérationnelles
------------------------
- Les secrets DB sont gérés par AWS Secrets Manager ; Ansible récupère le secret via la collection `amazon.aws` (lookup) et n'écrit jamais les secrets en clair.
- La migration Flyway est exécutée par Ansible via un conteneur Docker (Flyway image) pour garantir la reproductibilité.

Suppression de GitHub Actions
-----------------------------
Le dépôt utilise GitLab CI ; le dossier `.github/workflows` a été supprimé pour éviter la confusion.

--

Un workflow GitHub Actions fourni exécute les tests et construit l'image Docker
sur push/PR. Il ne pousse pas l'image vers un registre par défaut — adaptez le
workflow si vous souhaitez push vers ECR/ Docker Hub.

Bonnes pratiques
---------------
- Ne stockez pas de secrets en clair : utilisez `.env` local non commit, ou
	un gestionnaire de secrets en production (AWS Secrets Manager).
- Utilisez un backend Terraform distant (S3 + DynamoDB) pour collaborer.
- Ajoutez des tests d'intégration supplémentaires et métriques/monitoring.

Pour contributors
------------------
- Java 17, Maven 3.x requis.
- Commandes rapides :

```powershell
mvn clean test
mvn -DskipTests package
```

Pour toute modification d'infra : vérifier les modules sous `deployments/terraform`.