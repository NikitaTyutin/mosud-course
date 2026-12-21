-- Нашли категории в доставленных заказах всех штатов ES, RJ и MG тремя способами.
\set ON_ERROR_STOP on
-- Реальные пары категория/штат для доставленных заказов.
CREATE TEMP VIEW pairs05 AS
SELECT DISTINCT p.product_category_name AS category,c.customer_state AS state
FROM olist.products p JOIN olist.order_items i USING(product_id)
JOIN olist.orders o USING(order_id) JOIN olist.customers c USING(customer_id)
WHERE o.order_status='delivered' AND p.product_category_name IS NOT NULL;
CREATE TEMP VIEW candidates05 AS SELECT DISTINCT category FROM pairs05;
CREATE TEMP VIEW target05 AS
WITH target_states(state) AS (VALUES ('ES'),('RJ'),('MG'))
SELECT * FROM target_states;
-- Деление посредством двойного NOT EXISTS.
CREATE TEMP VIEW d05a AS SELECT c.category FROM candidates05 c
WHERE NOT EXISTS (SELECT 1 FROM target05 t
 WHERE NOT EXISTS (SELECT 1 FROM pairs05 p
 WHERE p.category=c.category AND p.state=t.state));
-- COUNT DISTINCT: LEFT JOIN важен при пустом делителе.
CREATE TEMP VIEW d05b AS SELECT c.category FROM candidates05 c
LEFT JOIN pairs05 p ON p.category=c.category
LEFT JOIN target05 t ON t.state=p.state
GROUP BY c.category HAVING count(DISTINCT t.state)=(SELECT count(*) FROM target05);
-- EXCEPT.
CREATE TEMP VIEW d05c AS SELECT c.category FROM candidates05 c
WHERE NOT EXISTS (SELECT state FROM target05
 EXCEPT SELECT p.state FROM pairs05 p WHERE p.category=c.category);
SELECT * FROM d05a ORDER BY category;
SELECT 'A/B' AS test,count(*) AS diff FROM (
 (SELECT * FROM d05a EXCEPT SELECT * FROM d05b)
 UNION ALL (SELECT * FROM d05b EXCEPT SELECT * FROM d05a)) d
UNION ALL SELECT 'A/C',count(*) FROM (
 (SELECT * FROM d05a EXCEPT SELECT * FROM d05c)
 UNION ALL (SELECT * FROM d05c EXCEPT SELECT * FROM d05a)) d;
-- Диагностика одной найденной категории.
SELECT p.product_category_name,c.customer_state,count(DISTINCT o.order_id) AS orders_count
FROM olist.products p JOIN olist.order_items i USING(product_id)
JOIN olist.orders o USING(order_id) JOIN olist.customers c USING(customer_id)
WHERE p.product_category_name=(SELECT min(category) FROM d05a)
AND o.order_status='delivered' AND c.customer_state IN (SELECT state FROM target05)
GROUP BY p.product_category_name,c.customer_state ORDER BY c.customer_state;
-- Пустой делитель: все кандидаты должны пройти.
WITH target_states(state) AS (SELECT state FROM target05 WHERE false)
SELECT count(*) AS empty_division FROM candidates05 c
WHERE NOT EXISTS (SELECT 1 FROM target_states t WHERE NOT EXISTS
 (SELECT 1 FROM pairs05 p WHERE p.category=c.category AND p.state=t.state));
SELECT count(*) AS all_candidates FROM candidates05;
DROP VIEW d05a,d05b,d05c,target05,candidates05,pairs05;
