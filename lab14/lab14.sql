-- Оптимизировали запрос с повторным вычислением суммы заказа и проверили эквивалентность.
\set ON_ERROR_STOP on
ANALYZE olist.orders;
ANALYZE olist.order_items;
-- Исходная форма: одна сумма вычисляется три раза для каждого заказа.
CREATE TEMP VIEW old14 AS
SELECT o.order_id,
 (SELECT sum(i.price+i.freight_value) FROM olist.order_items i
  WHERE i.order_id=o.order_id) AS order_sum,
 (SELECT sum(i.price+i.freight_value) FROM olist.order_items i
  WHERE i.order_id=o.order_id)*0.10 AS fee,
 CASE WHEN (SELECT sum(i.price+i.freight_value) FROM olist.order_items i
            WHERE i.order_id=o.order_id)>=100 THEN 'large' ELSE 'standard' END AS tier
FROM olist.orders o;
-- Оптимизированная форма: одна агрегация и левое соединение.
CREATE TEMP VIEW new14 AS
WITH item_sums AS (
 SELECT order_id,sum(price+freight_value) AS order_sum
 FROM olist.order_items GROUP BY order_id)
SELECT o.order_id,s.order_sum,s.order_sum*0.10 AS fee,
 CASE WHEN s.order_sum>=100 THEN 'large' ELSE 'standard' END AS tier
FROM olist.orders o LEFT JOIN item_sums s USING(order_id);
-- Сравниваем планы до/после; EXPLAIN ANALYZE исполняет полный SELECT.
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM old14;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM new14;
-- Эквивалентность в обоих направлениях.
SELECT 'old-new' AS direction,count(*) AS difference FROM (
 SELECT * FROM old14 EXCEPT SELECT * FROM new14) d
UNION ALL SELECT 'new-old',count(*) FROM (
 SELECT * FROM new14 EXCEPT SELECT * FROM old14) d;
SELECT * FROM new14 ORDER BY order_id LIMIT 20;
DROP VIEW old14,new14;
