# DAGs Airflow

| DAG | Rôle | Statut |
|---|---|---|
| `ingestion_bronze` | Récupère BODACC (API) et SIRENE (stock mensuel) et les dépose en bronze, partitionnés par date | En cours (jour 1) |
| `transformation_silver` | Nettoyage, typage, contrôles qualité, historisation SCD2 de SIRENE | Jour 2 |
| `indicateurs_gold` | Agrégats par semaine, secteur NAF et région, réconciliation | Jour 3 |

Les DAGs restent légers : la logique métier est dans `src/`, testée unitairement.
