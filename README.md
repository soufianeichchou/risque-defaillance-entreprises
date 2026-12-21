# Suivi des défaillances d'entreprises : pipeline de données pour le risque crédit

![Airflow](https://img.shields.io/badge/Airflow-3.4-017CEE?logo=apacheairflow&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-S3%20%7C%20IAM%20%7C%20Redshift-FF9900?logo=amazonaws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-IaC-7B42BC?logo=terraform&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.11+-3776AB?logo=python&logoColor=white)
![Statut](https://img.shields.io/badge/statut-en%20cours-yellow)

Pipeline data engineering qui croise deux sources publiques, **SIRENE** (INSEE) et **BODACC** (procédures collectives), pour suivre chaque semaine le risque de défaillance des entreprises par **secteur d'activité** et par **région**.

Le projet est construit comme une mission en ESN pour l'équipe risque crédit d'une banque : note de cadrage, infrastructure as code, données contrôlées et pipeline rejouable. Voir la [note de cadrage](docs/cadrage.md).

## Le besoin en une phrase

> Une banque veut savoir chaque semaine quels secteurs et quelles régions concentrent le plus de défaillances d'entreprises, pour ajuster sa politique de crédit.

## Architecture

```mermaid
flowchart LR
    A[SIRENE<br/>stock mensuel INSEE] --> C
    B[BODACC<br/>API DILA] --> C
    C{{Airflow}} --> D[(S3 bronze<br/>brut, partitionné par date)]
    D --> E[(S3 silver<br/>nettoyé, contrôlé, SCD2)]
    E --> F[(S3 gold<br/>indicateurs)]
    F --> G[(Redshift / DuckDB)]
```

| Couche | Contenu | Règles |
|---|---|---|
| **Bronze** | Données brutes telles que reçues | Partition `date=AAAA-MM-JJ`, écrasement à la relance (pas de doublon) |
| **Silver** | Données nettoyées et typées, historique des entreprises en SCD type 2 | Contrôles qualité bloquants |
| **Gold** | Procédures et taux de défaillance par semaine, secteur NAF et région | Réconciliation avec silver |

## Stack

| Besoin | Outil | Pourquoi |
|---|---|---|
| Orchestration | Apache Airflow 3 | Standard du marché, relances et suivi des runs |
| Stockage | Amazon S3 | Data lake en architecture medallion |
| Entrepôt | Amazon Redshift (démo), DuckDB (local) | Requêtes analytiques sur la couche gold |
| Infrastructure | Terraform | Infra reproductible, créée et détruite en une commande |
| Dev local | Docker Compose + LocalStack | AWS simulé en local, 0 euro de coût |
| Qualité | pytest, ruff, GitHub Actions | Tests et lint à chaque push |

## Démarrage rapide

Prérequis : Docker, Terraform >= 1.6, Python 3.11+.

```bash
cp .env.example .env              # puis adapter les valeurs
make up                           # Airflow + Postgres + LocalStack
make tf-init-local
make tf-apply-local               # bucket S3 bronze/silver/gold + rôle IAM sur LocalStack
```

Interface Airflow : http://localhost:8080 (identifiants dans `.env`).

Vérifier le bucket créé :

```bash
aws --endpoint-url http://localhost:4566 s3 ls s3://risque-defaillance-datalake-dev/
```

## Structure du dépôt

```
.
├── dags/                 # DAGs Airflow (orchestration uniquement)
├── src/
│   ├── config.py         # configuration lue depuis l'environnement
│   └── ingestion/        # récupération SIRENE et BODACC vers bronze
├── terraform/            # S3 (versioning, chiffrement, accès public bloqué) + IAM
├── tests/                # tests unitaires
├── docs/
│   └── cadrage.md        # note de cadrage de la mission
├── docker-compose.yml    # Airflow 3 + Postgres + LocalStack
└── Makefile              # commandes courantes
```

## Choix techniques

- **Idempotence** : chaque run écrit dans sa partition de date et l'écrase s'il est relancé. Rejouer un jour ne crée jamais de doublon.
- **Moindre privilège** : le rôle IAM d'Airflow n'a accès qu'au bucket du projet.
- **Sécurité S3** : versioning, chiffrement par défaut, accès public bloqué, purge des anciennes versions après 30 jours.
- **Coût maîtrisé** : tout le développement se fait sur LocalStack. Le déploiement AWS est court, puis `terraform destroy`.
- **Logique hors des DAGs** : les DAGs orchestrent, le code métier est dans `src/` et testé unitairement.

## Feuille de route

- [x] Note de cadrage
- [x] Environnement local (Airflow, LocalStack) et infrastructure Terraform
- [ ] DAG d'ingestion bronze (BODACC + SIRENE)
- [ ] Couche silver, contrôles qualité et historisation SCD2
- [ ] Couche gold, réconciliation et indicateurs
- [ ] CI GitHub Actions
- [ ] Déploiement de démonstration sur AWS

## Sources de données

- [Base SIRENE des entreprises](https://www.data.gouv.fr/fr/datasets/base-sirene-des-entreprises-et-de-leurs-etablissements-siren-siret/), INSEE, Licence Ouverte
- [BODACC, annonces commerciales](https://bodacc-datadila.opendatasoft.com/explore/dataset/annonces-commerciales/), DILA, Licence Ouverte
- [Code officiel géographique](https://www.insee.fr/fr/information/2560452), INSEE
