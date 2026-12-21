-- Выбрали оплаты кредитной картой от шести платежей и сравнили три эквивалентных запроса.
\set ON_ERROR_STOP on
-- Оплаты кредитной картой с рассрочкой от шести платежей.
CREATE TEMP VIEW q03a AS
SELECT order_id,payment_installments,payment_value
FROM olist.order_payments
WHERE payment_type='credit_card' AND payment_installments>=6;
-- Две последовательные выборки.
CREATE TEMP VIEW q03b AS
SELECT order_id,payment_installments,payment_value
FROM (SELECT * FROM olist.order_payments
      WHERE payment_type='credit_card') p
WHERE payment_installments>=6;
-- Ранняя проекция: сохраняем payment_type для фильтра.
CREATE TEMP VIEW q03c AS
WITH projected AS (
 SELECT order_id,payment_type,payment_installments,payment_value
 FROM olist.order_payments)
SELECT order_id,payment_installments,payment_value
FROM projected
WHERE payment_type='credit_card' AND payment_installments>=6;
SELECT * FROM q03a ORDER BY order_id,payment_installments,payment_value LIMIT 20;
-- Сравнение в обе стороны с учётом кратности строк.
SELECT 'a/b' AS test,count(*) AS diff FROM (
 (SELECT * FROM q03a EXCEPT ALL SELECT * FROM q03b)
 UNION ALL (SELECT * FROM q03b EXCEPT ALL SELECT * FROM q03a)) d
UNION ALL SELECT 'a/c',count(*) FROM (
 (SELECT * FROM q03a EXCEPT ALL SELECT * FROM q03c)
 UNION ALL (SELECT * FROM q03c EXCEPT ALL SELECT * FROM q03a)) d;
SELECT (SELECT count(*) FROM q03a) AS total,
       (SELECT count(*) FROM (SELECT DISTINCT * FROM q03a) d) AS unique_rows;
SELECT order_id,payment_installments,payment_value,count(*) AS copies
FROM q03a GROUP BY 1,2,3 HAVING count(*)>1
ORDER BY copies DESC,order_id LIMIT 20;
DROP VIEW q03a,q03b,q03c;
