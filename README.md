# Data Warehouse cloud pour l’analyse des ventes

Projet final du cours Big Data & Cloud Computing (sujet 11), ENSAE Dakar.
Réalisé par **Mohamed Abdoul Djalil TEGUERA**. 
Formatrice : Mously Diaw.

**Dashboard :** [Ouvrir le dashboard](https://datastudio.google.com/s/pZhbQXAem2Q)

## Objectifs

Centraliser les ventes d’une entreprise de distribution au Sénégal (2024-2026) dans un Data Warehouse cloud, contrôler leur qualité et suivre les indicateurs clés dans un tableau de bord.

## Architecture

```mermaid
flowchart LR
    A[7 fichiers CSV] --> B[(BigQuery : staging)]
    B -->|creation_dw.sql| C[(BigQuery : dw)]
    C -->|controles_qualite.sql| C
    C -->|vues_kpi.sql| D[(BigQuery : reporting)]
    D --> E[Data Studio]
```

| Composant | Rôle |
|---|---|
| `staging` | Données brutes chargées depuis les CSV |
| `dw` | Modèle en étoile |
| `reporting` | Vues prêtes pour le dashboard |
| Data Studio (ex-Looker Studio) | Visualisation |

## Modèle en étoile

```mermaid
flowchart TB
    D[dim_date] --- F[fact_sales]
    C[dim_customer] --- F
    P[dim_product] --- F
    F --- S[dim_store]
    F --- CH[dim_channel]
    F --- PA[dim_payment]
```

| Table | Lignes |
|---|---|
| `fact_sales` | 30 000 (16 195 commandes) |
| `dim_date` | 1 096 |
| `dim_customer` | 5 000 |
| `dim_product` | 200 |
| `dim_store` | 15 |
| `dim_channel` | 4 |
| `dim_payment` | 4 |

`fact_sales` est clusterisée sur `date_id`, `store_id`, `product_id`. Elle n’est pas partitionnée, car le sandbox supprime les partitions de plus de 60 jours.

## Règles de gestion

- CA net = `sales_amount - discount_amount`
- Marge nette = CA net - coût
- Les lignes annulées sont exclues des KPI, les lignes « En attente » sont incluses
- Les montants sont supposés en FCFA

## Résultats (hors annulations)

| Indicateur | Valeur |
|---|---|
| Lignes de vente | 28 787 |
| Commandes | 15 892 |
| CA net | 5 343 857 430 |
| Marge nette | 1 418 711 258 (26,55 %) |
| Panier moyen | 336 261 |
| Lignes à perte | 2 638 (-38 092 656) |

## Structure du dépôt

```
bdcc-data-warehouse-ventes/
├── README.md
├── docs/
│   └── documentation_technique.md
└── sql/
    ├── creation_dw.sql
    ├── controles_qualite.sql
    └── vues_kpi.sql
```

## Dépendances

- Un compte Google
- Google BigQuery (le mode sandbox suffit)
- Google Data Studio
- Les 7 fichiers CSV du projet (non inclus dans ce dépôt)

## Installation et exécution

1. Créer un projet Google Cloud (ici `bdcc-ventes`).
2. Dans BigQuery, créer les ensembles de données `staging`, `dw` et `reporting` (région EU).
3. Charger les 7 CSV dans `staging`, dans des tables préfixées `stg_`.
4. Exécuter `sql/creation_dw.sql`.
5. Exécuter `sql/controles_qualite.sql` (les tests bloquants doivent retourner 0).
6. Exécuter `sql/vues_kpi.sql`.
7. Connecter Data Studio aux vues de `reporting`.

## Dashboard

- Accueil
- Vue d’ensemble (6 indicateurs)
- Évolution des ventes
- Produits et rentabilité
- Magasins et canaux
- Clients

## Limites

- En mode sandbox, les tables et les vues expirent après 60 jours.
- Le genre est « Non renseigné » pour environ un tiers des clients.
