-- Сравнили множества товаров, купленных в GO и DF; проверили UNION, INTERSECT, EXCEPT.
\set ON_ERROR_STOP on
-- Мультимножества купленных товаров по штатам.
CREATE TEMP VIEW a02 AS
SELECT i.product_id FROM olist.order_items i
JOIN olist.orders o USING(order_id)
JOIN olist.customers c USING(customer_id)
WHERE o.order_status='delivered' AND c.customer_state='GO';
CREATE TEMP VIEW b02 AS
SELECT i.product_id FROM olist.order_items i
JOIN olist.orders o USING(order_id)
JOIN olist.customers c USING(customer_id)
WHERE o.order_status='delivered' AND c.customer_state='DF';
SELECT 'A' AS s,count(*) AS total,count(DISTINCT product_id) AS unique_n FROM a02
UNION ALL SELECT 'B',count(*),count(DISTINCT product_id) FROM b02;
CREATE TEMP VIEW u02 AS SELECT * FROM a02 UNION SELECT * FROM b02;
CREATE TEMP VIEW ua02 AS SELECT * FROM a02 UNION ALL SELECT * FROM b02;
CREATE TEMP VIEW i02 AS SELECT * FROM a02 INTERSECT SELECT * FROM b02;
CREATE TEMP VIEW ab02 AS SELECT * FROM a02 EXCEPT SELECT * FROM b02;
CREATE TEMP VIEW ba02 AS SELECT * FROM b02 EXCEPT SELECT * FROM a02;
-- Мощности, а также UNION ALL.
SELECT 'A' AS operation,count(DISTINCT product_id) FROM a02
UNION ALL SELECT 'B',count(DISTINCT product_id) FROM b02
UNION ALL SELECT 'A union B',count(*) FROM u02
UNION ALL SELECT 'A union all B',count(*) FROM ua02
UNION ALL SELECT 'A intersect B',count(*) FROM i02
UNION ALL SELECT 'A minus B',count(*) FROM ab02
UNION ALL SELECT 'B minus A',count(*) FROM ba02;
-- Коммутативность: симметрическая разность должна быть пустой.
WITH rev AS (SELECT * FROM b02 UNION SELECT * FROM a02)
SELECT count(*) AS diff_union FROM (
  (SELECT * FROM u02 EXCEPT SELECT * FROM rev)
  UNION ALL (SELECT * FROM rev EXCEPT SELECT * FROM u02)) d;
WITH rev AS (SELECT * FROM b02 INTERSECT SELECT * FROM a02)
SELECT count(*) AS diff_intersect FROM (
  (SELECT * FROM i02 EXCEPT SELECT * FROM rev)
  UNION ALL (SELECT * FROM rev EXCEPT SELECT * FROM i02)) d;
SELECT count(*) AS diff_minus FROM (
  (SELECT * FROM ab02 EXCEPT SELECT * FROM ba02)
  UNION ALL (SELECT * FROM ba02 EXCEPT SELECT * FROM ab02)) d;
-- Пересечение через EXISTS.
CREATE TEMP VIEW e02 AS SELECT DISTINCT a.product_id FROM a02 a
WHERE EXISTS (SELECT 1 FROM b02 b WHERE b.product_id=a.product_id);
SELECT count(*) AS diff_exists FROM (
  (SELECT * FROM i02 EXCEPT SELECT * FROM e02)
  UNION ALL (SELECT * FROM e02 EXCEPT SELECT * FROM i02)) d;
-- Дубликаты после UNION ALL.
SELECT product_id,count(*) AS copies FROM ua02
GROUP BY product_id HAVING count(*)>1 ORDER BY copies DESC,product_id LIMIT 20;
-- UNION, INTERSECT, EXCEPT удаляют повторы; SELECT и ALL сохраняют их.
DROP VIEW e02,ab02,ba02,i02,ua02,u02,a02,b02;
