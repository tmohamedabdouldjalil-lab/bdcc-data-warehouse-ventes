# Documentation technique

**Projet :** Data Warehouse cloud pour l’analyse des ventes (sujet 11)
**Auteur :** Mohamed Abdoul Djalil TEGUERA
**Formatrice :** Mously Diaw

## Sommaire

1. Contexte et besoin
2. Architecture
3. Données sources
4. Modèle de données
5. Pipeline de traitement
6. Optimisation
7. Qualité des données
8. Couche reporting et dashboard
9. Indicateurs et résultats
10. Reproduction du projet
11. Partage, limites et évolutions

## 1. Contexte et besoin

Une entreprise de distribution au Sénégal veut analyser ses ventes de 2024 à 2026. Le Data Warehouse doit permettre de répondre à ces questions :

- Comment évoluent le chiffre d’affaires et la marge ?
- Quels produits et catégories sont rentables ?
- Comment se répartissent les ventes par magasin, canal et paiement ?
- Quel est le profil des clients ?

## 2. Architecture

```mermaid
flowchart TD
    A[7 fichiers CSV] -->|chargement| B[(staging : tables stg_)]
    B -->|creation_dw.sql| C[(dw : modèle en étoile)]
    C -->|vues_kpi.sql| D[(reporting : vues)]
    D --> E[Data Studio]
    Q[controles_qualite.sql] -.->|vérifie| C
```

Le projet suit une logique **ELT** (Extract, Load, Transform) : les données sont chargées brutes dans BigQuery, puis transformées en SQL. Il n’y a donc pas d’outil de transformation externe à installer.

| Choix | Justification |
|---|---|
| BigQuery (sandbox) | Service géré, stockage en colonnes adapté à l’analyse, utilisable sans carte bancaire |
| Région EU | Les trois ensembles de données sont au même endroit, ce qui permet de les croiser |
| Trois couches | Séparer les données brutes, le modèle et la restitution |
| Data Studio (ex-Looker Studio) | Connexion directe à BigQuery et partage par un lien |

## 3. Données sources

Sept fichiers CSV fournis dans le cadre du cours.

| Table | Lignes | Contenu |
|---|---|---|
| `fact_sales` | 30 000 (16 195 commandes) | Lignes de vente |
| `dim_date` | 1 096 | Calendrier |
| `dim_customer` | 5 000 | Clients |
| `dim_product` | 200 | Produits |
| `dim_store` | 15 | Magasins |
| `dim_channel` | 4 | Canaux de vente |
| `dim_payment` | 4 | Moyens de paiement |

Aucune valeur manquante, aucun doublon et aucune clé orpheline n’ont été constatés. Le genre vaut « Non renseigné » pour environ un tiers des clients.

## 4. Modèle de données

Le modèle est un **schéma en étoile** : une table de faits au centre, reliée directement à six dimensions. Les jointures sont simples et les analyses par axe sont faciles.

```mermaid
erDiagram
    dim_date ||--o{ fact_sales : date_id
    dim_customer ||--o{ fact_sales : customer_id
    dim_product ||--o{ fact_sales : product_id
    dim_store ||--o{ fact_sales : store_id
    dim_channel ||--o{ fact_sales : channel_id
    dim_payment ||--o{ fact_sales : payment_id
```

**Grain :** une ligne de `fact_sales` correspond à une ligne de commande. Une commande peut avoir plusieurs lignes.

### Table de faits `fact_sales`

| Colonne | Description |
|---|---|
| `sales_line_id` | Identifiant de la ligne de vente |
| `order_id` | Identifiant de la commande |
| `date_id`, `customer_id`, `product_id`, `store_id`, `channel_id`, `payment_id` | Clés vers les dimensions |
| `quantity` | Quantité vendue |
| `unit_price` | Prix unitaire |
| `discount_amount` | Montant de la remise |
| `sales_amount` | Montant brut (quantité x prix unitaire) |
| `unit_cost` | Coût unitaire |
| `cost_amount` | Coût de la ligne |
| `gross_margin` | Marge brute, avant remise |
| `order_status` | Statut de la ligne |
| `is_cancelled` | Vrai si le statut est « Annulée » |
| `is_loss` | Vrai si la marge brute est négative |

### Dimensions

| Table | Clé | Attributs |
|---|---|---|
| `dim_date` | `date_id` | full_date, day, month, month_name, quarter, year, week_number, day_of_week, is_weekend |
| `dim_customer` | `customer_id` | customer_name, city, region, gender, age_group, registration_date |
| `dim_product` | `product_id` | product_name, category, brand, unit_cost, list_price, product_size |
| `dim_store` | `store_id` | store_name, city, region, store_type |
| `dim_channel` | `channel_id` | channel_name |
| `dim_payment` | `payment_id` | payment_method |

## 5. Pipeline de traitement

| Étape | Action | Résultat |
|---|---|---|
| 1. Chargement | Import manuel des CSV dans BigQuery | Tables `staging.stg_*` |
| 2. Modélisation | `creation_dw.sql` | 7 tables dans `dw` |
| 3. Contrôle | `controles_qualite.sql` | Rapport de contrôle |
| 4. Restitution | `vues_kpi.sql` | 6 vues dans `reporting` |
| 5. Visualisation | Connexion de Data Studio | Dashboard |

Transformations appliquées :

- `full_date` et `registration_date` sont converties au type `DATE`.
- `fact_sales` est dédoublonnée avec `SELECT DISTINCT`.
- Les indicateurs `is_cancelled` et `is_loss` sont ajoutés.

Les scripts utilisent `CREATE OR REPLACE` : ils peuvent être relancés sans créer de doublons.

## 6. Optimisation

`fact_sales` est **clusterisée** sur `date_id`, `store_id` et `product_id`. BigQuery regroupe ainsi les valeurs proches, ce qui peut réduire les données lues lors d’un filtrage.

Elle n’est pas **partitionnée**, car le sandbox supprime les partitions de plus de 60 jours, ce qui effacerait l’historique. Avec 30 000 lignes, le gain de performance reste faible : le clustering illustre surtout la bonne pratique à plus grande échelle.

## 7. Qualité des données

| Contrôle bloquant | Règle | Résultat attendu |
|---|---|---|
| Doublons | `sales_line_id` est unique | 0 |
| Clients, produits, magasins, dates | Chaque clé existe dans sa dimension | 0 |
| Canaux et paiements | Chaque clé existe dans sa dimension | 0 |
| Quantité | Strictement positive | 0 |
| Montant des ventes | `quantity * unit_price`, à 1 près | 0 |
| Marge brute | `sales_amount - cost_amount`, à 1 près | 0 |

Tous les contrôles bloquants retournent 0.

| Contrôle d’information | Résultat |
|---|---|
| Lignes annulées | 1 213 |
| Lignes à perte avant remise | 250 |
| Remises supérieures à 50 % du montant | 0 |

## 8. Couche reporting et dashboard

| Vue | Contenu |
|---|---|
| `v_ventes_detail` | Faits joints aux dimensions, CA net et marge nette |
| `v_kpi_mensuel` | Indicateurs par mois |
| `v_top_produits` | CA, marge et quantité par produit |
| `v_ventes_magasin` | CA, marge et commandes par magasin |
| `v_ventes_canal` | CA, commandes et panier moyen par canal et année |
| `v_ventes_categorie` | CA, marge et taux de marge par catégorie et année |

Les vues agrégées excluent les lignes annulées. `v_ventes_detail` les conserve : il faut filtrer sur `is_cancelled`.

Le dashboard comprend : un accueil, une vue d’ensemble (6 indicateurs), l’évolution des ventes, les produits et la rentabilité, les magasins et canaux, les clients, et des filtres.

[Ouvrir le dashboard](https://datastudio.google.com/s/pZhbQXAem2Q)

## 9. Indicateurs et résultats

### Règles de gestion

- La remise est déduite du montant des ventes.
- Les lignes annulées sont exclues, les lignes « En attente » sont incluses.
- Les montants sont supposés en FCFA.
- 1 302 commandes ont des lignes de statuts différents : l’exclusion se fait ligne par ligne.

| Indicateur | Formule | Valeur |
|---|---|---|
| Lignes de vente | `COUNT(*)` | 28 787 |
| Commandes | `COUNT(DISTINCT order_id)` | 15 892 |
| CA net | `SUM(sales_amount - discount_amount)` | 5 343 857 430 |
| Marge nette | CA net - `SUM(cost_amount)` | 1 418 711 258 |
| Taux de marge | Marge nette / CA net | 26,55 % |
| Panier moyen | CA net / commandes | 336 261 |
| Lignes à perte | Marge nette < 0 | 2 638 (-38 092 656) |

### Principaux constats

- Le CA mensuel est stable, autour de 150 millions.
- Les magasins sont homogènes (338 à 371 millions).
- Canaux : magasin physique 54,8 %, e-commerce 25,2 %, application 14,8 %, téléphone 5,2 %.
- Chaque moyen de paiement représente environ 25 %.
- La répartition par région et par âge est équilibrée.
- Le magasin physique reste le principal canal, suivi de l’e-commerce.
- Les lignes à perte passent de 250 avant remise à 2 638 après remise.

### Analyse des ventes à perte

| Catégorie | Lignes à perte | Perte (millions) | Part de la perte |
|---|---|---|---|
| Électronique | 689 | 10,26 | 26,9 % |
| Mode | 589 | 7,90 | 20,7 % |
| Sport | 437 | 6,99 | 18,3 % |
| Beauté | 471 | 6,34 | 16,7 % |
| Maison | 233 | 4,35 | 11,4 % |
| Épicerie | 219 | 2,25 | 5,9 % |

| Remise | Lignes | Lignes à perte | Marge nette (millions) |
|---|---|---|---|
| Sans remise | 13 049 | 0 | 938,4 |
| Jusqu’à 10 % | 5 705 | 0 | 296,2 |
| De 10 à 20 % | 8 659 | 1 672 (19,3 %) | 200,1 |
| Plus de 20 % | 1 374 | 966 (70,3 %) | -16,0 |

**Recommandations :** accorder sans validation les remises jusqu’à 10 % ; entre 10 et 20 %, vérifier que le prix remisé reste supérieur au coût ; au-delà de 20 %, exiger l’autorisation d’un responsable ; suivre les pertes par tranche de remise.

Un plafonnement ne ferait pas forcément récupérer toute la perte : certaines ventes n’auraient peut-être pas eu lieu sans remise.

## 10. Reproduction du projet

1. Créer un projet Google Cloud (`bdcc-ventes`).
2. Créer les ensembles de données `staging`, `dw` et `reporting` en région EU.
3. Charger les 7 CSV dans `staging`, avec le préfixe `stg_`.
4. Exécuter `creation_dw.sql` et vérifier le nombre de lignes par table.
5. Exécuter `controles_qualite.sql`.
6. Exécuter `vues_kpi.sql`.
7. Connecter Data Studio aux vues de `reporting`.

L’identifiant d’un projet Google Cloud est unique : avec un autre identifiant, le remplacer dans les trois scripts.

## 11. Partage, limites et évolutions

**Partage :**

- [Dashboard](https://datastudio.google.com/s/pZhbQXAem2Q)
- [Code source et documentation sur GitHub](https://github.com/tmohamedabdouldjalil-lab/bdcc-data-warehouse-ventes)

**Limites :**

- En sandbox, les tables et les vues expirent après 60 jours.
- Le chargement des CSV est manuel.
- La devise n’est pas confirmée.
- Le genre est peu renseigné, ce qui limite l’analyse par genre.

**Évolutions possibles :** chargement automatisé, partitionnement par date avec la facturation activée, gestion des droits d’accès par rôle.

## Conclusion

Ce projet met en place un Data Warehouse cloud en étoile, avec BigQuery pour le stockage et les transformations SQL, et Data Studio pour la visualisation. Les trois couches séparent les données sources, le modèle et la restitution. Les contrôles de qualité, les vues et le dashboard permettent de suivre les ventes et d’agir sur les remises qui détruisent la marge.
