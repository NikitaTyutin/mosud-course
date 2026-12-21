-- Сравнили планы поиска продавцов до и после создания составного и функционального индексов.
\set ON_ERROR_STOP on
-- Вариант 5: sellers, небольшой штат и город.
-- Сначала проверить исходные индексы. PK не удалять.
SELECT indexname,indexdef FROM pg_indexes
WHERE schemaname='olist' AND tablename='sellers' ORDER BY indexname;
DROP INDEX IF EXISTS olist.idx_lab13_seller_state_city,
 olist.idx_lab13_seller_state_city_lower;
ANALYZE olist.sellers;
-- Выбираем существующий город в штате с наименьшим числом продавцов.
-- В psql \gset сохраняет единственную строку как переменные.
WITH states AS (
 SELECT seller_state,count(*) AS n FROM olist.sellers
 WHERE seller_state IS NOT NULL AND seller_city IS NOT NULL
 GROUP BY seller_state),
cities AS (
 SELECT seller_state,seller_city,count(*) AS n FROM olist.sellers
 WHERE seller_state IS NOT NULL AND seller_city IS NOT NULL
 GROUP BY seller_state,seller_city)
SELECT c.seller_state AS target_state,c.seller_city AS target_city
FROM cities c JOIN states s USING(seller_state)
ORDER BY s.n,c.n,c.seller_state,c.seller_city LIMIT 1
\gset
-- Крупнейший штат для низкоселективного предиката.
SELECT seller_state AS broad_state FROM olist.sellers
WHERE seller_state IS NOT NULL GROUP BY seller_state
ORDER BY count(*) DESC,seller_state LIMIT 1
\gset
SELECT :'target_state' AS selected_state, :'target_city' AS selected_city,
 count(*) AS matching_sellers,
 round(100.0*count(*)/NULLIF((SELECT count(*) FROM olist.sellers),0),3) AS pct
FROM olist.sellers WHERE seller_state=:'target_state' AND seller_city=:'target_city';
-- План до вторичного индекса, исходный запрос без LIMIT.
EXPLAIN (ANALYZE, BUFFERS)
SELECT seller_id,seller_state,seller_city FROM olist.sellers
WHERE seller_state=:'target_state' AND seller_city=:'target_city';
CREATE INDEX idx_lab13_seller_state_city ON olist.sellers(seller_state,seller_city);
ANALYZE olist.sellers;
EXPLAIN (ANALYZE, BUFFERS)
SELECT seller_id,seller_state,seller_city FROM olist.sellers
WHERE seller_state=:'target_state' AND seller_city=:'target_city';
SELECT pg_size_pretty(pg_relation_size('olist.idx_lab13_seller_state_city')) AS index_size;
-- Низкая селективность: крупнейший штат, без условия города.
SELECT :'broad_state' AS selected_state,count(*) AS sellers_count,
 round(100.0*count(*)/NULLIF((SELECT count(*) FROM olist.sellers),0),3) AS pct
FROM olist.sellers WHERE seller_state=:'broad_state';
EXPLAIN (ANALYZE, BUFFERS)
SELECT seller_id,seller_state,seller_city FROM olist.sellers
WHERE seller_state=:'broad_state';
DROP INDEX IF EXISTS olist.idx_lab13_seller_state_city;
-- Сравнение без/с функциональным индексом для регистронезависимого поиска.
EXPLAIN (ANALYZE, BUFFERS)
SELECT seller_id,seller_state,seller_city FROM olist.sellers
WHERE seller_state=:'target_state' AND lower(seller_city)=lower(:'target_city');
CREATE INDEX idx_lab13_seller_state_city_lower
ON olist.sellers(seller_state,lower(seller_city)) INCLUDE(seller_id);
ANALYZE olist.sellers;
EXPLAIN (ANALYZE, BUFFERS)
SELECT seller_id,seller_state,seller_city FROM olist.sellers
WHERE seller_state=:'target_state' AND lower(seller_city)=lower(:'target_city');
SELECT pg_size_pretty(pg_relation_size('olist.idx_lab13_seller_state_city_lower')) AS index_size;
DROP INDEX IF EXISTS olist.idx_lab13_seller_state_city,
 olist.idx_lab13_seller_state_city_lower;
