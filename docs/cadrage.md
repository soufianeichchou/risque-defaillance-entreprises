# Note de cadrage : suivi des défaillances d'entreprises

| | |
|---|---|
| **Client** | Banque de détail, direction des risques, équipe risque crédit entreprises |
| **Prestataire** | ESN, équipe data engineering (1 data engineer junior) |
| **Version** | 1.0 du 21/12/2026 |
| **Statut** | Validé pour démarrage |

## 1. Contexte

La banque finance des TPE et PME dans toute la France. Pour ajuster sa politique d'octroi de crédit et ses provisions, l'équipe risque veut savoir chaque semaine quels secteurs d'activité et quelles régions concentrent le plus de défaillances.
Aujourd'hui ce suivi est fait à la main à partir d'extractions ponctuelles, sans historique fiable ni contrôle. L'objectif est de le remplacer par un pipeline automatisé, rejouable et contrôlé, alimenté par des données publiques.

## 2. Objectifs

1. Ingérer automatiquement les données SIRENE et BODACC dans un data lake AWS.
2. Produire des tables propres et contrôlées, prêtes à être consommées par l'équipe risque.
3. Calculer chaque semaine le nombre de procédures collectives et le taux de défaillance par secteur (NAF) et par région.
4. Conserver l'historique des entreprises (changement d'activité, de siège, cessation) pour pouvoir recalculer un indicateur à une date passée.

## 3. Sources de données

| Source | Producteur | Contenu | Fréquence | Accès |
|---|---|---|---|---|
| SIRENE, stock unités légales et établissements | INSEE (via data.gouv.fr) | Toutes les entreprises françaises : SIREN, code NAF, état administratif, adresse du siège | Mensuelle | Fichiers stock CSV / Parquet |
| BODACC, annonces de procédures collectives | DILA | Ouvertures de sauvegarde, redressement et liquidation judiciaire | Quotidienne | API open data (Opendatasoft) |
| COG (Code officiel géographique) | INSEE | Correspondance commune, département, région | Annuelle | Fichier CSV |

Clé de jointure entre les sources : le **SIREN** (9 chiffres).

## 4. Indicateurs attendus

| Indicateur | Définition | Axes |
|---|---|---|
| Nombre de procédures | Nombre d'annonces BODACC de procédure collective publiées sur la période | Semaine, secteur NAF (section et division), région |
| Taux de défaillance | Procédures de la période / entreprises actives dans SIRENE au début de la période | Semaine, secteur, région |
| Répartition par type | Part de sauvegarde, redressement et liquidation | Semaine, secteur, région |
| Évolution | Variation par rapport à la semaine précédente et à la même semaine N-1 | Secteur, région |

## 5. Périmètre

**Dans le périmètre**
- Ingestion SIRENE (stock mensuel) et BODACC (annonces quotidiennes, procédures collectives uniquement).
- Architecture medallion sur S3 : bronze (brut), silver (nettoyé, typé, dédoublonné), gold (agrégats métier).
- Historisation SCD type 2 des entreprises SIRENE.
- Contrôles qualité bloquants et réconciliation entre couches.
- Orchestration Airflow, infrastructure en Terraform, tests et intégration continue.

**Hors périmètre**
- Scoring ou modèle de machine learning.
- Temps réel ou streaming.
- Données internes de la banque (encours, clients).
- Tableau de bord de restitution (les tables gold sont le livrable).

## 6. Exigences non fonctionnelles

| Exigence | Traduction technique |
|---|---|
| Rejouable sans doublon | Écriture par partition de date (`date=AAAA-MM-JJ`) en mode écrasement, chargements idempotents |
| Traçable | Chaque ligne porte sa source, sa date d'ingestion et l'identifiant du run Airflow |
| Contrôlé | Contrôles qualité (unicité, non nullité, formats SIREN et NAF, volumétrie) qui bloquent le pipeline en cas d'échec |
| Réconcilié | Comptages bronze, silver et gold comparés à chaque run, écarts journalisés |
| Robuste | 3 relances automatiques espacées de 5 minutes sur les appels externes |
| Reproductible | Infrastructure décrite en Terraform, environnement local identique via Docker et LocalStack |
| Sobre en coût | Développement 100 % local, déploiement AWS court sur crédits gratuits puis `terraform destroy` |

## 7. Architecture cible

```
SIRENE (data.gouv.fr) ─┐
                        ├─> Airflow ─> S3 bronze ─> S3 silver (SCD2) ─> S3 gold ─> Redshift / DuckDB
BODACC (API DILA) ─────┘                  contrôles qualité + réconciliation à chaque étape
```

- **Orchestration** : Apache Airflow (Docker Compose en local).
- **Stockage** : Amazon S3, un bucket avec les préfixes `bronze/`, `silver/`, `gold/`, versioning activé, accès public bloqué.
- **Entrepôt** : Amazon Redshift pour la démonstration AWS, DuckDB en local.
- **Infrastructure** : Terraform (S3, IAM), testé sur LocalStack avant AWS.
- **Qualité et CI** : tests Python (pytest), contrôles de données, GitHub Actions.

## 8. Hypothèses et risques

| Risque ou hypothèse | Impact | Mesure |
|---|---|---|
| Fichier stock SIRENE volumineux (plusieurs Go) | Temps et mémoire d'ingestion | Lecture des seules colonnes utiles, format Parquet |
| API BODACC indisponible ou limitée en débit | Run en échec | Relances automatiques, pagination, run rejouable |
| Journée sans annonce BODACC (week-end, jour férié) | Faux positif d'alerte | 0 ligne accepté avec un avertissement, pas un échec |
| SIREN absent de SIRENE (entreprise non diffusible) | Procédure non rattachée à un secteur | Comptée dans une catégorie « non rattaché », taux de rattachement suivi |
| Décalage entre stock SIRENE mensuel et BODACC quotidien | Dénominateur légèrement daté | Hypothèse acceptée et documentée |

## 9. Planning

| Sprint | Contenu | Livrable |
|---|---|---|
| Jour 1 | Cadrage, structure du repo, Docker (Airflow, LocalStack), Terraform, DAG d'ingestion bronze | DAG vert, fichiers en bronze, relance sans doublon |
| Jour 2 | Couche silver, contrôles qualité, historisation SCD2 de SIRENE | Tables silver contrôlées, historique des entreprises |
| Jour 3 | Couche gold, réconciliation, tests et CI, README, déploiement AWS court puis destruction | Indicateurs gold, CI verte, démonstration sur AWS |

## 10. Critères d'acceptation

- [ ] Le DAG s'exécute de bout en bout sans erreur sur l'environnement local.
- [ ] Relancer le DAG sur une même date ne crée aucun doublon.
- [ ] Un contrôle qualité en échec arrête le pipeline avant la couche suivante.
- [ ] Les comptages sont réconciliés entre bronze, silver et gold.
- [ ] L'historique SCD2 permet de retrouver le secteur et la région d'une entreprise à une date donnée.
- [ ] Les tables gold contiennent les indicateurs de la section 4 par semaine, secteur et région.
- [ ] L'infrastructure se crée et se détruit entièrement avec Terraform.
- [ ] La CI exécute les tests à chaque push.
