-- Соединили заказы, позиции и оплаты; устранили завышение сумм предварительной агрегацией.
\set ON_ERROR_STOP on
-- Суммарная оплата на заказ; категории агрегируются до соединения.
CREATE TEMP VIEW pay04 AS
SELECT order_id,count(*) AS payment_rows,sum(payment_value) AS paid
FROM olist.order_payments GROUP BY order_id;
CREATE TEMP VIEW cat04 AS
SELECT i.order_id,coalesce(p.product_category_name,'[без категории]') AS category,
       count(*) AS item_rows,sum(i.price+i.freight_value) AS gross
FROM olist.order_items i JOIN olist.products p USING(product_id)
GROUP BY i.order_id,coalesce(p.product_category_name,'[без категории]');
CREATE TEMP VIEW totals04 AS
SELECT order_id,sum(gross) AS order_gross FROM cat04 GROUP BY order_id;
-- Аналитическое распределение оплаты по категориям пропорционально gross.
-- LEFT JOIN сохраняет заказы без оплаты или товарных позиций.
CREATE TEMP VIEW summary04 AS
SELECT o.order_id,c.category,c.item_rows,c.gross,p.paid,t.order_gross,
       p.paid*c.gross/nullif(t.order_gross,0) AS allocated_payment
FROM olist.orders o
LEFT JOIN pay04 p USING(order_id)
LEFT JOIN cat04 c USING(order_id)
LEFT JOIN totals04 t USING(order_id);
SELECT * FROM summary04 ORDER BY order_id,category LIMIT 30;
-- Сводка по категориям; оплату заказа целиком здесь не суммируем.
SELECT category,count(DISTINCT order_id) AS orders_count,
       sum(gross) AS item_value,sum(allocated_payment) AS allocated_payment
FROM summary04 WHERE category IS NOT NULL GROUP BY category
ORDER BY allocated_payment DESC NULLS LAST,category;
-- Контроль распределения для заказов с положительной суммой и оплатой.
SELECT count(*) AS allocation_errors FROM (
 SELECT order_id FROM summary04 WHERE order_gross>0 AND paid IS NOT NULL
 GROUP BY order_id,paid
 HAVING abs(sum(allocated_payment)-paid)>0.01) d;
-- Антисоединение: заказ без платежа.
SELECT o.order_id FROM olist.orders o LEFT JOIN pay04 p USING(order_id)
WHERE p.order_id IS NULL ORDER BY o.order_id;
-- Ошибочный JOIN: m позиций × n платежей, оба итога искажены.
SELECT count(*) AS joined_rows,sum(i.price+i.freight_value) AS inflated_items,
       sum(p.payment_value) AS inflated_payments
FROM olist.order_items i JOIN olist.order_payments p USING(order_id);
-- Коррекция: каждый общий заказ учитывается один раз.
WITH items AS (
 SELECT order_id,count(*) AS item_rows,sum(price+freight_value) AS item_total
 FROM olist.order_items GROUP BY order_id)
SELECT count(*) AS matched_orders,sum(i.item_rows) AS item_rows,
       sum(i.item_total) AS correct_items,sum(p.paid) AS correct_payments
FROM items i JOIN pay04 p USING(order_id);
WITH counts AS (SELECT order_id,count(*) AS m FROM olist.order_items GROUP BY order_id)
SELECT order_id,m,p.payment_rows,m*p.payment_rows AS bad_rows
FROM counts JOIN pay04 p USING(order_id)
WHERE m>1 AND p.payment_rows>1 ORDER BY bad_rows DESC,order_id LIMIT 10;
DROP VIEW summary04,totals04,cat04,pay04;
