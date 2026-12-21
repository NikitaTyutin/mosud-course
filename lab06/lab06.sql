-- Нашли товары с числом продаж выше среднего по категории; сравнили подзапрос и JOIN.
\set ON_ERROR_STOP on
-- Число продаж = число позиций заказа с product_id.
-- Включаем товары без продаж (0), исключаем неизвестные категории.
CREATE TEMP TABLE sales06 AS
SELECT p.product_id,p.product_category_name AS category,
       count(i.order_item_id) AS sales_count
FROM olist.products p LEFT JOIN olist.order_items i USING(product_id)
WHERE p.product_category_name IS NOT NULL
GROUP BY p.product_id,p.product_category_name;
-- Основное решение: коррелированный скалярный подзапрос.
CREATE TEMP VIEW q06a AS
SELECT s.product_id,s.category,s.sales_count FROM sales06 s
WHERE s.sales_count > (
 SELECT avg(t.sales_count) FROM sales06 t WHERE t.category=s.category);
-- Альтернатива через предварительную группировку и JOIN.
CREATE TEMP VIEW q06b AS
WITH category_mean AS (
 SELECT category,avg(sales_count) AS avg_sales FROM sales06 GROUP BY category)
SELECT s.product_id,s.category,s.sales_count
FROM sales06 s JOIN category_mean m USING(category)
WHERE s.sales_count>m.avg_sales;
SELECT q.*,round(m.mean_sales,2) AS category_avg
FROM q06b q JOIN (SELECT category,avg(sales_count) AS mean_sales
FROM sales06 GROUP BY category) m USING(category)
ORDER BY q.category,q.sales_count DESC,q.product_id;
SELECT count(*) AS diff FROM (
 (SELECT * FROM q06a EXCEPT SELECT * FROM q06b)
 UNION ALL (SELECT * FROM q06b EXCEPT SELECT * FROM q06a)) d;
-- ANY: товар продаётся чаще хотя бы одного товара той же категории.
SELECT s.product_id,s.category,s.sales_count FROM sales06 s
WHERE s.sales_count>ANY(SELECT t.sales_count FROM sales06 t
WHERE t.category=s.category)
ORDER BY s.category,s.sales_count DESC,s.product_id LIMIT 20;
-- ALL: лидеры каждой категории (включая равные максимумы).
SELECT s.product_id,s.category,s.sales_count FROM sales06 s
WHERE s.sales_count>=ALL(SELECT t.sales_count FROM sales06 t
WHERE t.category=s.category)
ORDER BY s.category,s.product_id;
DROP VIEW q06a,q06b;
DROP TABLE sales06;
