-- 04_vues_kpi.sql : couche reporting (vues lues par le dashboard)
-- Règles : chiffre d'affaires NET = sales_amount - discount_amount ; commandes annulées exclues.

-- Vue détaillée : faits + dimensions jointes (source principale du dashboard)
CREATE OR REPLACE VIEW `bdcc-ventes.reporting.v_ventes_detail` AS
SELECT
  f.sales_line_id, f.order_id, d.full_date, d.year, d.quarter, d.month, d.month_name, d.is_weekend,
  c.customer_id, c.city AS client_ville, c.region AS client_region, c.gender, c.age_group,
  p.product_name, p.category, p.brand,
  s.store_name, s.city AS magasin_ville, s.region AS magasin_region, s.store_type,
  ch.channel_name, pay.payment_method,
  f.quantity, f.unit_price, f.discount_amount,
  f.sales_amount AS sales_amount_brut,
  f.sales_amount - f.discount_amount AS net_sales_amount,
  f.cost_amount,
  f.sales_amount - f.discount_amount - f.cost_amount AS net_margin,
  (f.sales_amount - f.discount_amount - f.cost_amount) < 0 AS is_loss_net,
  f.order_status, f.is_cancelled
FROM `bdcc-ventes.dw.fact_sales` f
JOIN `bdcc-ventes.dw.dim_date`     d   ON f.date_id = d.date_id
JOIN `bdcc-ventes.dw.dim_customer` c   ON f.customer_id = c.customer_id
JOIN `bdcc-ventes.dw.dim_product`  p   ON f.product_id = p.product_id
JOIN `bdcc-ventes.dw.dim_store`    s   ON f.store_id = s.store_id
JOIN `bdcc-ventes.dw.dim_channel`  ch  ON f.channel_id = ch.channel_id
JOIN `bdcc-ventes.dw.dim_payment`  pay ON f.payment_id = pay.payment_id;

-- KPI mensuels
CREATE OR REPLACE VIEW `bdcc-ventes.reporting.v_kpi_mensuel` AS
SELECT year, month,
  ROUND(SUM(net_sales_amount)) AS chiffre_affaires,
  ROUND(SUM(sales_amount_brut)) AS chiffre_affaires_brut,
  ROUND(SUM(discount_amount)) AS remises,
  ROUND(SUM(net_margin)) AS marge,
  ROUND(SAFE_DIVIDE(SUM(net_margin), SUM(net_sales_amount)), 3) AS taux_marge,
  COUNT(DISTINCT order_id) AS nb_commandes,
  ROUND(SAFE_DIVIDE(SUM(net_sales_amount), COUNT(DISTINCT order_id))) AS panier_moyen,
  SUM(quantity) AS quantite_vendue
FROM `bdcc-ventes.reporting.v_ventes_detail`
WHERE NOT is_cancelled
GROUP BY year, month;

-- Produits
CREATE OR REPLACE VIEW `bdcc-ventes.reporting.v_top_produits` AS
SELECT product_name, category, brand,
  ROUND(SUM(net_sales_amount)) AS chiffre_affaires,
  ROUND(SUM(net_margin)) AS marge,
  SUM(quantity) AS quantite_vendue
FROM `bdcc-ventes.reporting.v_ventes_detail`
WHERE NOT is_cancelled
GROUP BY product_name, category, brand;

-- Magasins
CREATE OR REPLACE VIEW `bdcc-ventes.reporting.v_ventes_magasin` AS
SELECT store_name, magasin_ville, magasin_region, store_type,
  ROUND(SUM(net_sales_amount)) AS chiffre_affaires,
  ROUND(SUM(net_margin)) AS marge,
  COUNT(DISTINCT order_id) AS nb_commandes
FROM `bdcc-ventes.reporting.v_ventes_detail`
WHERE NOT is_cancelled
GROUP BY store_name, magasin_ville, magasin_region, store_type;

-- Canaux de vente
CREATE OR REPLACE VIEW `bdcc-ventes.reporting.v_ventes_canal` AS
SELECT channel_name, year,
  ROUND(SUM(net_sales_amount)) AS chiffre_affaires,
  COUNT(DISTINCT order_id) AS nb_commandes,
  ROUND(SAFE_DIVIDE(SUM(net_sales_amount), COUNT(DISTINCT order_id))) AS panier_moyen
FROM `bdcc-ventes.reporting.v_ventes_detail`
WHERE NOT is_cancelled
GROUP BY channel_name, year;

-- Catégories de produits
CREATE OR REPLACE VIEW `bdcc-ventes.reporting.v_ventes_categorie` AS
SELECT category, year,
  ROUND(SUM(net_sales_amount)) AS chiffre_affaires,
  ROUND(SUM(net_margin)) AS marge,
  ROUND(SAFE_DIVIDE(SUM(net_margin), SUM(net_sales_amount)), 3) AS taux_marge
FROM `bdcc-ventes.reporting.v_ventes_detail`
WHERE NOT is_cancelled
GROUP BY category, year;

-- Vérification : nombre de lignes de chaque vue
SELECT 'v_ventes_detail' AS vue, COUNT(*) AS nb_lignes FROM `bdcc-ventes.reporting.v_ventes_detail`
UNION ALL SELECT 'v_kpi_mensuel', COUNT(*) FROM `bdcc-ventes.reporting.v_kpi_mensuel`
UNION ALL SELECT 'v_top_produits', COUNT(*) FROM `bdcc-ventes.reporting.v_top_produits`
UNION ALL SELECT 'v_ventes_magasin', COUNT(*) FROM `bdcc-ventes.reporting.v_ventes_magasin`
UNION ALL SELECT 'v_ventes_canal', COUNT(*) FROM `bdcc-ventes.reporting.v_ventes_canal`
UNION ALL SELECT 'v_ventes_categorie', COUNT(*) FROM `bdcc-ventes.reporting.v_ventes_categorie`;
