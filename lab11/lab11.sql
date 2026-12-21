-- Создали представления и рекурсивные запросы для иерархии штатов и городов.
\set ON_ERROR_STOP on
BEGIN;
DROP MATERIALIZED VIEW IF EXISTS lab.mv_monthly_state_sales;
DROP VIEW IF EXISTS lab.v_order_summary;
CREATE VIEW lab.v_order_summary AS
SELECT o.order_id,o.order_purchase_timestamp,c.customer_state,
       count(i.order_item_id) AS items_count,
       coalesce(sum(i.price+i.freight_value),0) AS total_value
FROM olist.orders o JOIN olist.customers c USING(customer_id)
LEFT JOIN olist.order_items i USING(order_id)
GROUP BY o.order_id,o.order_purchase_timestamp,c.customer_state;
CREATE MATERIALIZED VIEW lab.mv_monthly_state_sales AS
SELECT date_trunc('month',order_purchase_timestamp)::date AS month,
       customer_state,count(*) AS orders_count,sum(total_value) AS sales
FROM lab.v_order_summary GROUP BY 1,2;
REFRESH MATERIALIZED VIEW lab.mv_monthly_state_sales;
-- Аналитический запрос, три именованных CTE.
WITH monthly AS (
 SELECT * FROM lab.mv_monthly_state_sales WHERE month IS NOT NULL),
state_total AS (
 SELECT customer_state,sum(sales) AS total FROM monthly GROUP BY customer_state),
ranked AS (
 SELECT *,dense_rank() OVER(ORDER BY total DESC) AS position FROM state_total)
SELECT * FROM ranked ORDER BY position,customer_state;
-- Иерархия страна → штат → город.
DROP TABLE IF EXISTS lab.geo_tree;
CREATE TABLE lab.geo_tree (
 node_id text PRIMARY KEY,parent_id text REFERENCES lab.geo_tree(node_id),
 node_type text NOT NULL CHECK(node_type IN ('country','state','city')),
 node_name text NOT NULL);
INSERT INTO lab.geo_tree VALUES ('BR',NULL,'country','Brazil');
INSERT INTO lab.geo_tree
SELECT 'ST:'||customer_state,'BR','state',customer_state
FROM olist.customers WHERE customer_state IS NOT NULL GROUP BY customer_state;
WITH counts AS (
 SELECT customer_state,customer_city,count(*) AS n FROM olist.customers
 WHERE customer_state IS NOT NULL AND customer_city IS NOT NULL GROUP BY 1,2),
ranked AS (
 SELECT *,row_number() OVER(PARTITION BY customer_state
 ORDER BY n DESC,customer_city) AS rn FROM counts)
INSERT INTO lab.geo_tree
SELECT 'CT:'||customer_state||':'||customer_city,'ST:'||customer_state,'city',customer_city
FROM ranked WHERE rn<=20;
-- Поддерево RS.
WITH RECURSIVE tree AS (
 SELECT 0 AS depth,node_id,parent_id,node_name,ARRAY[node_id] AS path
 FROM lab.geo_tree WHERE node_id='ST:RS'
 UNION ALL
 SELECT t.depth+1,g.node_id,g.parent_id,g.node_name,t.path||g.node_id
 FROM tree t JOIN lab.geo_tree g ON g.parent_id=t.node_id
 WHERE NOT g.node_id=ANY(t.path))
SELECT depth,node_id,array_to_string(path,' / ') AS path,node_name
FROM tree ORDER BY path;
-- Цепочка предков первого города RS.
WITH RECURSIVE ancestors AS (
 SELECT 0 AS depth,node_id,parent_id,node_name,ARRAY[node_id] AS path
 FROM lab.geo_tree WHERE node_id=(
 SELECT min(node_id) FROM lab.geo_tree WHERE parent_id='ST:RS')
 UNION ALL
 SELECT a.depth+1,g.node_id,g.parent_id,g.node_name,a.path||g.node_id
 FROM ancestors a JOIN lab.geo_tree g ON g.node_id=a.parent_id
 WHERE NOT g.node_id=ANY(a.path))
SELECT depth,node_id,node_name,array_to_string(path,' / ') AS path
FROM ancestors ORDER BY depth;
-- Все потомки каждого штата.
WITH RECURSIVE d AS (
 SELECT node_id AS root,node_id,ARRAY[node_id] AS path,0 AS depth
 FROM lab.geo_tree WHERE node_type='state'
 UNION ALL
 SELECT d.root,g.node_id,d.path||g.node_id,d.depth+1
 FROM d JOIN lab.geo_tree g ON g.parent_id=d.node_id
 WHERE NOT g.node_id=ANY(d.path))
SELECT root,count(*) FILTER(WHERE depth>0) AS descendants
FROM d GROUP BY root ORDER BY root;
COMMIT;
