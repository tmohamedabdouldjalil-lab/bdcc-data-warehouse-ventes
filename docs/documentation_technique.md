# Documentation technique

## Projet : Data Warehouse cloud pour l'analyse des ventes (sujet 11)

**Auteur :** Mohamed Abdoul Djalil TEGUERA\
**Formatrice :** Mously Diaw

------------------------------------------------------------------------

## Sommaire

1.  [Contexte et besoin](#1-contexte-et-besoin)
2.  [Architecture technique](#2-architecture-technique)
3.  [Présentation des données
    sources](#3-présentation-des-données-sources)
4.  [Modèle de données](#4-modèle-de-données)
5.  [Pipeline de traitement](#5-pipeline-de-traitement)
6.  [Optimisation des performances](#6-optimisation-des-performances)
7.  [Qualité et fiabilité des
    données](#7-qualité-et-fiabilité-des-données)
8.  [Couche reporting et dashboard](#8-couche-reporting-et-dashboard)
9.  [Indicateurs et principaux
    résultats](#9-indicateurs-et-principaux-résultats)
10. [Reproduction du projet](#10-reproduction-du-projet)
11. [Partage, limites et
    perspectives](#11-partage-limites-et-perspectives)

------------------------------------------------------------------------

## 1. Contexte et besoin

Le projet consiste à concevoir et mettre en place un Data Warehouse
cloud destiné à l'analyse des ventes d'une entreprise de distribution au
Sénégal, sur la période 2024-2026.

L'objectif est de centraliser les données commerciales dans un
environnement structuré afin de faciliter leur exploitation et de
permettre le suivi des performances de l'entreprise.

Le système doit notamment permettre de répondre aux questions suivantes
:

-   Comment évoluent le chiffre d'affaires et la marge au fil du temps ?
-   Quels sont les produits et les catégories les plus rentables ?
-   Comment se répartissent les ventes selon les magasins, les canaux de
    distribution et les moyens de paiement ?
-   Quel est le profil de la clientèle ?
-   Quels sont les magasins et les canaux qui contribuent le plus au
    chiffre d'affaires ?

La solution repose sur **Google BigQuery** pour le stockage et le
traitement des données, ainsi que sur **Looker Studio** pour leur
visualisation.

## 2. Architecture technique

Le projet repose sur une architecture organisée en trois couches :
`staging`, `dw` et `reporting`.

``` mermaid
flowchart TD
    A[7 fichiers CSV] -->|Chargement| B[(staging : tables stg_)]
    B -->|creation_dw.sql| C[(dw : modèle en étoile)]
    C -->|vues_kpi.sql| D[(reporting : vues SQL)]
    D --> E[Looker Studio]
    Q[controles_qualite.sql] -.->|Contrôles| C
```

Le projet suit une approche **ELT (Extract, Load, Transform)**. Les
fichiers CSV sont d'abord chargés dans BigQuery, puis les
transformations sont réalisées directement en SQL.

Cette approche permet de centraliser les traitements dans BigQuery et
d'éviter le recours à un outil de transformation externe.

### Technologies et choix techniques

  -----------------------------------------------------------------------
  Technologie / choix                 Justification
  ----------------------------------- -----------------------------------
  Google BigQuery (Sandbox)           Entrepôt de données cloud géré,
                                      adapté aux traitements analytiques
                                      et accessible dans le cadre du
                                      projet sans carte bancaire.

  Région EU                           Les trois ensembles de données sont
                                      hébergés dans la même région, ce
                                      qui facilite les opérations entre
                                      les différentes couches.

  Architecture en trois couches       Séparation des données sources, des
                                      données structurées et des données
                                      destinées à l'analyse.

  SQL                                 Langage utilisé pour les
                                      transformations, les contrôles et
                                      la création des vues analytiques.

  Looker Studio                       Outil de visualisation permettant
                                      de connecter directement les vues
                                      BigQuery et de concevoir un tableau
                                      de bord interactif.
  -----------------------------------------------------------------------

## 3. Présentation des données sources

Les données proviennent de sept fichiers CSV fournis dans le cadre du
cours. Chaque fichier correspond à une table de faits ou à une dimension
du futur entrepôt de données.

  Table source                Nombre de lignes Contenu
  ---------------- --------------------------- -------------------------------
  `fact_sales`       30 000 (16 195 commandes) Lignes de vente
  `dim_date`                             1 096 Informations calendaires
  `dim_customer`                         5 000 Informations sur les clients
  `dim_product`                            200 Informations sur les produits
  `dim_store`                               15 Informations sur les magasins
  `dim_channel`                              4 Canaux de vente
  `dim_payment`                              4 Moyens de paiement

### État initial des données

Les contrôles effectués sur les données sources n'ont révélé aucune
valeur manquante, aucun doublon ni aucune clé étrangère orpheline.

Une particularité concerne la variable `gender` de la table clients :
environ un tiers des clients possède la valeur « Non renseigné ». Cette
situation doit être prise en compte lors de l'interprétation des
analyses relatives au genre.

## 4. Modèle de données

### 4.1. Choix du modèle

Le Data Warehouse repose sur un **schéma en étoile (Star Schema)**. Il
est constitué d'une table de faits centrale, `fact_sales`, reliée
directement à six tables de dimensions.

Cette organisation permet de séparer les mesures quantitatives des
informations descriptives et facilite les analyses selon plusieurs axes
: temps, clients, produits, magasins, canaux et moyens de paiement.

### 4.2. Schéma relationnel

``` mermaid
erDiagram
    dim_date ||--o{ fact_sales : date_id
    dim_customer ||--o{ fact_sales : customer_id
    dim_product ||--o{ fact_sales : product_id
    dim_store ||--o{ fact_sales : store_id
    dim_channel ||--o{ fact_sales : channel_id
    dim_payment ||--o{ fact_sales : payment_id
```

### 4.3. Grain de la table de faits

Le grain correspond au niveau de détail représenté par une ligne dans la
table de faits.

Dans ce projet, une ligne de `fact_sales` représente une ligne de
commande et non une commande complète. Une commande peut donc être
constituée de plusieurs lignes correspondant à différents produits.

Cette précision est importante pour éviter de confondre le nombre de
lignes de vente avec le nombre de commandes.

### 4.4. Table de faits : `fact_sales`

  -----------------------------------------------------------------------
  Colonne                             Description
  ----------------------------------- -----------------------------------
  `sales_line_id`                     Identifiant unique de la ligne de
                                      vente.

  `order_id`                          Identifiant de la commande.

  `date_id`, `customer_id`,           Clés étrangères vers les
  `product_id`, `store_id`,           dimensions.
  `channel_id`, `payment_id`          

  `quantity`                          Quantité vendue.

  `unit_price`                        Prix unitaire.

  `discount_amount`                   Montant de la remise accordée.

  `sales_amount`                      Montant brut de la vente (quantité
                                      × prix unitaire).

  `unit_cost`                         Coût unitaire du produit.

  `cost_amount`                       Coût total de la ligne.

  `gross_margin`                      Marge brute avant déduction de la
                                      remise.

  `order_status`                      Statut de la ligne de commande.

  `is_cancelled`                      Indique si la ligne est annulée.

  `is_loss`                           Indique si la marge brute avant
                                      remise est négative.
  -----------------------------------------------------------------------

### 4.5. Tables de dimensions

  -----------------------------------------------------------------------
  Table                   Clé primaire            Principaux attributs
  ----------------------- ----------------------- -----------------------
  `dim_date`              `date_id`               `full_date`, `day`,
                                                  `month`, `month_name`,
                                                  `quarter`, `year`,
                                                  `week_number`,
                                                  `day_of_week`,
                                                  `is_weekend`

  `dim_customer`          `customer_id`           `customer_name`,
                                                  `city`, `region`,
                                                  `gender`, `age_group`,
                                                  `registration_date`

  `dim_product`           `product_id`            `product_name`,
                                                  `category`, `brand`,
                                                  `unit_cost`,
                                                  `list_price`,
                                                  `product_size`

  `dim_store`             `store_id`              `store_name`, `city`,
                                                  `region`, `store_type`

  `dim_channel`           `channel_id`            `channel_name`

  `dim_payment`           `payment_id`            `payment_method`
  -----------------------------------------------------------------------

Les dimensions permettent de contextualiser les ventes et de faciliter
les analyses multidimensionnelles.

## 5. Pipeline de traitement

Le pipeline de traitement comprend cinq étapes principales.

  --------------------------------------------------------------------------
  Étape                   Opération                  Résultat
  ----------------------- -------------------------- -----------------------
  1\. Chargement          Importation manuelle des   Tables `staging.stg_*`
                          fichiers CSV dans          
                          BigQuery.                  

  2\. Modélisation        Exécution du script        7 tables dans `dw`
                          `creation_dw.sql`.         

  3\. Contrôle qualité    Exécution de               Résultats des contrôles
                          `controles_qualite.sql`.   

  4\. Restitution         Exécution de               6 vues dans `reporting`
                          `vues_kpi.sql`.            

  5\. Visualisation       Connexion de Looker Studio Tableau de bord
                          aux vues SQL.              interactif
  --------------------------------------------------------------------------

### Principales transformations

Les transformations suivantes sont réalisées dans BigQuery :

-   Conversion des champs `full_date` et `registration_date` au type
    `DATE`.
-   Suppression des doublons exacts dans la table de faits à l'aide de
    `SELECT DISTINCT`.
-   Création des indicateurs booléens `is_cancelled` et `is_loss`.
-   Calcul et préparation des informations nécessaires à l'analyse
    commerciale.

Les scripts utilisent l'instruction `CREATE OR REPLACE`, ce qui permet
de recréer les tables et les vues à chaque exécution sans avoir à
supprimer manuellement les objets existants.

## 6. Optimisation des performances

### Clustering

La table `fact_sales` est clusterisée sur les colonnes suivantes :

-   `date_id`
-   `store_id`
-   `product_id`

Le clustering permet à BigQuery d'organiser les données selon les
colonnes choisies. Lorsqu'une requête utilise des filtres sur ces
colonnes, BigQuery peut réduire la quantité de données à lire, ce qui
contribue à améliorer les performances et à limiter les coûts de
traitement.

### Absence de partitionnement

La table n'est pas partitionnée. Ce choix est lié aux contraintes de
l'environnement BigQuery Sandbox, notamment aux limitations de
conservation des données partitionnées.

Avec un volume de 30 000 lignes, le gain de performance attendu du
partitionnement reste par ailleurs limité. Le clustering constitue donc
principalement une mise en pratique d'une technique d'optimisation
destinée à être pertinente sur des volumes plus importants.

## 7. Qualité et fiabilité des données

Des contrôles SQL ont été mis en place afin de vérifier la cohérence et
la fiabilité des données intégrées dans le Data Warehouse.

### 7.1. Contrôles bloquants

  ---------------------------------------------------------------------------------
  Contrôle              Règle appliquée                            Résultat attendu
  --------------------- ------------------------------ ----------------------------
  Doublons              Unicité de `sales_line_id`.                               0

  Intégrité             Existence de chaque client,                 0 clé orpheline
  référentielle         produit, magasin et date dans  
                        sa dimension.                  

  Canaux et paiements   Existence des clés dans les                 0 clé orpheline
                        dimensions correspondantes.    

  Quantité              Quantité strictement positive.                   0 anomalie

  Montant des ventes    Cohérence entre                                  0 anomalie
                        `quantity × unit_price` et     
                        `sales_amount`, avec une       
                        tolérance de 1.                

  Marge brute           Cohérence entre                                  0 anomalie
                        `sales_amount - cost_amount`   
                        et `gross_margin`, avec une    
                        tolérance de 1.                
  ---------------------------------------------------------------------------------

**Résultat :** tous les contrôles bloquants retournent zéro anomalie.

### 7.2. Contrôles informatifs

Certains contrôles permettent de mieux connaître les caractéristiques
commerciales des données sans nécessairement signaler une anomalie.

  -----------------------------------------------------------------------
  Contrôle                                                       Résultat
  ------------------------------ ----------------------------------------
  Lignes annulées                                                   1 213

  Lignes présentant une marge                                         250
  brute négative avant remise    

  Remises supérieures à 50 % du        Comptage réalisé par le script SQL
  montant des ventes             
  -----------------------------------------------------------------------

Ces contrôles permettent notamment d'identifier les situations qui
méritent une attention particulière lors de l'analyse des performances
commerciales.

## 8. Couche reporting et dashboard

### 8.1. Vues analytiques

La couche `reporting` contient six vues SQL destinées à alimenter les
analyses et le tableau de bord.

  -----------------------------------------------------------------------
  Vue                                 Contenu
  ----------------------------------- -----------------------------------
  `v_ventes_detail`                   Détail des ventes enrichi par les
                                      dimensions, avec calcul du CA net
                                      et de la marge après remise.

  `v_kpi_mensuel`                     Évolution mensuelle des principaux
                                      indicateurs commerciaux.

  `v_top_produits`                    Classement des produits selon le
                                      chiffre d'affaires, la marge et les
                                      quantités vendues.

  `v_ventes_magasin`                  Analyse du chiffre d'affaires, de
                                      la marge et des commandes par
                                      magasin.

  `v_ventes_canal`                    Analyse du chiffre d'affaires, des
                                      commandes et du panier moyen par
                                      canal et par année.

  `v_ventes_categorie`                Analyse du chiffre d'affaires, de
                                      la marge et du taux de marge par
                                      catégorie et par année.
  -----------------------------------------------------------------------

Les vues agrégées excluent les lignes annulées.

En revanche, la vue `v_ventes_detail` conserve l'ensemble des lignes, y
compris les lignes annulées. Un filtrage sur `is_cancelled` est donc
nécessaire pour reproduire les règles de gestion retenues dans les
analyses.

### 8.2. Organisation du dashboard

Le tableau de bord réalisé avec Looker Studio est organisé autour des
pages suivantes :

-   **Accueil :** présentation générale du projet.
-   **Vue d'ensemble :** suivi des six principaux indicateurs de
    performance.
-   **Évolution des ventes :** analyse temporelle du chiffre d'affaires
    et de la marge.
-   **Produits et rentabilité :** identification des produits et
    catégories les plus performants.
-   **Magasins et canaux :** comparaison des performances commerciales.
-   **Clients :** analyse du profil et de la répartition de la
    clientèle.

Des filtres interactifs permettent de modifier le périmètre des analyses
selon les dimensions disponibles.

**Accès au dashboard :** \[Insérer le lien de partage Looker Studio\]

## 9. Indicateurs et principaux résultats

### 9.1. Règles de gestion

Les indicateurs sont calculés selon les conventions suivantes :

-   Le chiffre d'affaires net correspond au montant des ventes après
    déduction des remises.
-   Les lignes annulées sont exclues des calculs.
-   Les lignes dont le statut est « En attente » sont conservées.
-   Les montants sont supposés exprimés en FCFA.
-   Les calculs sont réalisés au niveau de la ligne de vente.

Une particularité concerne les commandes composées de lignes ayant des
statuts différents : 1 302 commandes sont concernées. L'exclusion des
annulations est donc effectuée au niveau de chaque ligne et non de la
commande entière.

### 9.2. Principaux indicateurs

  ------------------------------------------------------------------------------------------
  Indicateur            Formule                                                       Valeur
  --------------------- --------------------------------------- ----------------------------
  Lignes de vente       `COUNT(*)`                                                    28 787

  Commandes             `COUNT(DISTINCT order_id)`                                    15 892

  CA net                `SUM(sales_amount - discount_amount)`                  5 343 857 430

  Marge après remise    CA net - `SUM(cost_amount)`                            1 418 711 258

  Taux de marge         Marge après remise / CA net                                  26,55 %

  Panier moyen          CA net / nombre de commandes                                 336 261

  Lignes à marge        Nombre de lignes concernées                                    2 638
  négative après remise                                         

  Montant cumulé des    Somme des marges négatives                               -38 092 656
  marges négatives                                              
  ------------------------------------------------------------------------------------------

### 9.3. Principaux constats

**Évolution du chiffre d'affaires**

Le chiffre d'affaires mensuel présente une évolution relativement
stable, autour de 150 millions de FCFA.

**Performances des magasins**

Les magasins affichent des niveaux de chiffre d'affaires relativement
homogènes, compris entre 338 et 371 millions de FCFA.

**Répartition des ventes par canal**

-   Magasin physique : 54,8 %.
-   E-commerce : 25,2 %.
-   Application : 14,8 %.
-   Téléphone : 5,2 %.

Le magasin physique reste le principal canal de distribution, suivi du
commerce électronique.

**Moyens de paiement**

La répartition des ventes entre les différents moyens de paiement est
relativement équilibrée, chacun représentant environ un quart du total.

**Profil des clients**

La répartition de la clientèle par région et par tranche d'âge est
relativement équilibrée.

**Impact des remises sur la rentabilité**

La prise en compte des remises modifie sensiblement l'analyse de la
rentabilité : le nombre de lignes présentant une marge négative passe de
250 avant remise à 2 638 après remise.

Ce constat souligne l'importance de prendre en compte les politiques de
remise dans le suivi de la performance commerciale.

## 10. Reproduction du projet

Cette section présente les étapes nécessaires pour reconstruire le Data
Warehouse dans un nouvel environnement Google Cloud.

### Prérequis

-   Un compte Google.
-   Un projet Google Cloud.
-   Un accès à BigQuery.
-   Un accès à Looker Studio.
-   Les sept fichiers CSV sources.
-   Les trois scripts SQL du projet.

### Étapes de reproduction

**Étape 1 : Création du projet**

Créer un projet Google Cloud. L'identifiant utilisé dans le projet
initial est `bdcc-ventes`.

**Étape 2 : Création des ensembles de données**

Créer les trois datasets suivants dans BigQuery :

-   `staging`
-   `dw`
-   `reporting`

Les trois ensembles de données doivent être créés dans la région EU.

**Étape 3 : Chargement des données**

Importer les sept fichiers CSV dans le dataset `staging`, en respectant
le préfixe `stg_` pour les noms des tables.

**Étape 4 : Construction du Data Warehouse**

Exécuter le script `creation_dw.sql` afin de créer la table de faits et
les six dimensions.

Vérifier ensuite le nombre de lignes de chaque table.

**Étape 5 : Contrôle qualité**

Exécuter `controles_qualite.sql` pour vérifier l'intégrité, la cohérence
et la qualité des données.

**Étape 6 : Création des vues analytiques**

Exécuter `vues_kpi.sql` pour créer les six vues du dataset `reporting`.

**Étape 7 : Création du dashboard**

Connecter Looker Studio aux vues du dataset `reporting`, puis
reconstruire ou consulter le tableau de bord.

### Adaptation à un autre projet Google Cloud

L'identifiant d'un projet Google Cloud étant unique, il faut remplacer
`bdcc-ventes` par le nouvel identifiant dans les trois scripts SQL si un
autre projet est utilisé.

## 11. Partage, limites et perspectives

### 11.1. Partage du projet

Les éléments du projet sont mis à disposition à travers les supports
suivants :

-   **Dashboard :** \[Insérer le lien Looker Studio\]
-   **Code source et scripts SQL :** \[Insérer le lien GitHub\]
-   **Documentation technique :** présent document.

### 11.2. Limites identifiées

Plusieurs limites sont à prendre en considération :

-   **Environnement Sandbox :** les limitations de conservation des
    données et des objets BigQuery ne permettent pas de garantir une
    disponibilité permanente du Data Warehouse.
-   **Chargement manuel :** l'importation des fichiers CSV n'est pas
    automatisée.
-   **Devise :** l'unité monétaire des montants n'est pas explicitement
    confirmée dans les données sources.
-   **Informations clients :** le genre est insuffisamment renseigné
    pour permettre une analyse totalement représentative selon cette
    variable.
-   **Périmètre des données :** les résultats dépendent exclusivement
    des informations disponibles dans les sept fichiers sources.

### 11.3. Perspectives d'évolution

Plusieurs améliorations pourraient être envisagées :

1.  **Automatisation du chargement :** mettre en place un processus
    d'intégration automatique des nouveaux fichiers ou des nouvelles
    données.
2.  **Partitionnement :** activer le partitionnement de la table de
    faits par date dans un environnement BigQuery adapté, afin
    d'améliorer les performances sur des volumes plus importants.
3.  **Gestion des accès :** mettre en place une gestion des droits par
    rôle pour sécuriser l'accès aux données.
4.  **Amélioration de la qualité des données :** renforcer le
    renseignement des informations clients et documenter les unités
    monétaires.
5.  **Évolutivité :** intégrer de nouvelles sources de données afin
    d'enrichir les analyses commerciales.

------------------------------------------------------------------------

## Conclusion

Ce projet a permis de mettre en place un Data Warehouse cloud structuré
autour d'un modèle en étoile, avec BigQuery pour le stockage et les
traitements SQL, et Looker Studio pour la visualisation.

L'architecture en trois couches assure une séparation claire entre les
données sources, les données modélisées et les données destinées à
l'analyse.

Les contrôles qualité, les vues analytiques et le tableau de bord
permettent de disposer d'un environnement cohérent pour suivre les
performances commerciales et faciliter la prise de décision.
