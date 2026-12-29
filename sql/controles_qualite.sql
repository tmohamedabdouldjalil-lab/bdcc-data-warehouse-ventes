-- 03_controles_qualite.sql : contrôles de qualité du Data Warehouse
-- BLOQUANT : doit valoir 0 | INFO : cas métier à documenter

SELECT 'Doublons sur sales_line_id' AS controle, 'BLOQUANT' AS type, COUNT(*) - COUNT(DISTINCT sales_line_id) AS resultat, '0' AS attendu
FROM `bdcc-ventes.dw.fact_sales`
UNION ALL SELECT 'Clients inconnus', 'BLOQUANT', COUNT(*), '0'
FROM `bdcc-ventes.dw.fact_sales` WHERE customer_id NOT IN (SELECT customer_id FROM `bdcc-ventes.dw.dim_customer`)
UNION ALL SELECT 'Produits inconnus', 'BLOQUANT', COUNT(*), '0'
FROM `bdcc-ventes.dw.fact_sales` WHERE product_id NOT IN (SELECT product_id FROM `bdcc-ventes.dw.dim_product`)
UNION ALL SELECT 'Magasins inconnus', 'BLOQUANT', COUNT(*), '0'
FROM `bdcc-ventes.dw.fact_sales` WHERE store_id NOT IN (SELECT store_id FROM `bdcc-ventes.dw.dim_store`)
UNION ALL SELECT 'Dates inconnues', 'BLOQUANT', COUNT(*), '0'
FROM `bdcc-ventes.dw.fact_sales` WHERE date_id NOT IN (SELECT date_id FROM `bdcc-ventes.dw.dim_date`)
UNION ALL SELECT 'Canaux ou paiements inconnus', 'BLOQUANT', COUNT(*), '0'
FROM `bdcc-ventes.dw.fact_sales`
WHERE channel_id NOT IN (SELECT channel_id FROM `bdcc-ventes.dw.dim_channel`)
   OR payment_id NOT IN (SELECT payment_id FROM `bdcc-ventes.dw.dim_payment`)
UNION ALL SELECT 'Quantité <= 0', 'BLOQUANT', COUNT(*), '0'
FROM `bdcc-ventes.dw.fact_sales` WHERE quantity <= 0
UNION ALL SELECT 'Ventes <> quantité x prix', 'BLOQUANT', COUNT(*), '0'
FROM `bdcc-ventes.dw.fact_sales` WHERE ABS(sales_amount - quantity * unit_price) > 1
UNION ALL SELECT 'Marge <> ventes - coût', 'BLOQUANT', COUNT(*), '0'
FROM `bdcc-ventes.dw.fact_sales` WHERE ABS(gross_margin - (sales_amount - cost_amount)) > 1
UNION ALL SELECT 'Commandes annulées', 'INFO', COUNTIF(is_cancelled), 'à exclure du CA'
FROM `bdcc-ventes.dw.fact_sales`
UNION ALL SELECT 'Ventes à perte (marge < 0)', 'INFO', COUNTIF(is_loss), 'à analyser'
FROM `bdcc-ventes.dw.fact_sales`
UNION ALL SELECT 'Remises > 50 % du montant', 'INFO', COUNTIF(discount_amount > 0.5 * sales_amount), 'à analyser'
FROM `bdcc-ventes.dw.fact_sales`;
