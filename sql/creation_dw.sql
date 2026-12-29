-- 02_creation_dw.sql : tables finales du Data Warehouse (schéma en étoile)
-- Source : dataset staging (données brutes) -> Cible : dataset dw

-- Dimensions
CREATE OR REPLACE TABLE `bdcc-ventes.dw.dim_date` AS
SELECT date_id, DATE(full_date) AS full_date, day, month, month_name,
       quarter, year, week_number, day_of_week, is_weekend
FROM `bdcc-ventes.staging.stg_dim_date`;

CREATE OR REPLACE TABLE `bdcc-ventes.dw.dim_customer` AS
SELECT customer_id, customer_name, city, region, gender, age_group,
       DATE(registration_date) AS registration_date
FROM `bdcc-ventes.staging.stg_dim_customer`;

CREATE OR REPLACE TABLE `bdcc-ventes.dw.dim_product` AS
SELECT product_id, product_name, category, brand, unit_cost, list_price, product_size
FROM `bdcc-ventes.staging.stg_dim_product`;

CREATE OR REPLACE TABLE `bdcc-ventes.dw.dim_store` AS
SELECT store_id, store_name, city, region, store_type
FROM `bdcc-ventes.staging.stg_dim_store`;

CREATE OR REPLACE TABLE `bdcc-ventes.dw.dim_channel` AS
SELECT channel_id, channel_name
FROM `bdcc-ventes.staging.stg_dim_channel`;

CREATE OR REPLACE TABLE `bdcc-ventes.dw.dim_payment` AS
SELECT payment_id, payment_method
FROM `bdcc-ventes.staging.stg_dim_payment`;

-- Table de faits (dédoublonnée, avec 2 indicateurs utiles, clusterisée)
CREATE OR REPLACE TABLE `bdcc-ventes.dw.fact_sales`
CLUSTER BY date_id, store_id, product_id AS
SELECT DISTINCT
  sales_line_id, order_id, date_id, customer_id, product_id, store_id,
  channel_id, payment_id, quantity, unit_price, discount_amount,
  sales_amount, unit_cost, cost_amount, gross_margin, order_status,
  order_status = 'Annulée' AS is_cancelled,
  gross_margin < 0         AS is_loss
FROM `bdcc-ventes.staging.stg_fact_sales`;

-- Vérification : nombre de lignes par table (attendu : 1096, 5000, 200, 15, 4, 4, 30000)
SELECT 'dim_date' AS table_name, COUNT(*) AS nb_lignes FROM `bdcc-ventes.dw.dim_date`
UNION ALL SELECT 'dim_customer', COUNT(*) FROM `bdcc-ventes.dw.dim_customer`
UNION ALL SELECT 'dim_product',  COUNT(*) FROM `bdcc-ventes.dw.dim_product`
UNION ALL SELECT 'dim_store',    COUNT(*) FROM `bdcc-ventes.dw.dim_store`
UNION ALL SELECT 'dim_channel',  COUNT(*) FROM `bdcc-ventes.dw.dim_channel`
UNION ALL SELECT 'dim_payment',  COUNT(*) FROM `bdcc-ventes.dw.dim_payment`
UNION ALL SELECT 'fact_sales',   COUNT(*) FROM `bdcc-ventes.dw.fact_sales`;
