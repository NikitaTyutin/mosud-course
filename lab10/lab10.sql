-- Рассчитали показатели продаж, динамику, ранги продавцов и итоги оконными функциями.
\set ON_ERROR_STOP on
-- Агрегаты по штатам: одна строка на доставленный заказ.
WITH order_value AS (
 SELECT order_id,sum(price) AS revenue,sum(freight_value) AS freight
 FROM olist.order_items GROUP BY order_id)
SELECT c.customer_state,count(*) AS orders_count,
       sum(v.revenue) AS revenue,avg(v.revenue) AS avg_order_value,
       min(v.revenue) AS min_order,max(v.revenue) AS max_order
FROM olist.orders o JOIN olist.customers c USING(customer_id)
JOIN order_value v USING(order_id) WHERE o.order_status='delivered'
GROUP BY c.customer_state HAVING count(*)>=100
ORDER BY revenue DESC,c.customer_state;
-- Месячная динамика: агрегаты и накопительная сумма.
WITH monthly AS (
 SELECT date_trunc('month',o.order_purchase_timestamp)::date AS month,
        sum(i.price) AS revenue,count(DISTINCT o.order_id) AS orders_count
 FROM olist.orders o JOIN olist.order_items i USING(order_id)
 WHERE o.order_status='delivered' AND o.order_purchase_timestamp IS NOT NULL
 GROUP BY 1)
SELECT month,orders_count,revenue,
       sum(revenue) OVER(ORDER BY month ROWS UNBOUNDED PRECEDING) AS cumulative,
       lag(revenue) OVER(ORDER BY month) AS prev_revenue,
       round(100*(revenue-lag(revenue) OVER(ORDER BY month))
        /nullif(lag(revenue) OVER(ORDER BY month),0),2) AS growth_pct,
       avg(revenue) OVER(ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) AS moving_avg
FROM monthly ORDER BY month;
-- Ранг продавца в каждом штате; top-3 с детерминированным tie-break.
WITH seller_sales AS (
 SELECT s.seller_state,s.seller_id,sum(i.price) AS revenue
 FROM olist.sellers s JOIN olist.order_items i USING(seller_id)
 GROUP BY s.seller_state,s.seller_id),
ranked AS (
 SELECT *,row_number() OVER(PARTITION BY seller_state ORDER BY revenue DESC NULLS LAST,seller_id) AS rn,
 dense_rank() OVER(PARTITION BY seller_state ORDER BY revenue DESC NULLS LAST) AS dr,
 round(100*revenue/nullif(sum(revenue) OVER(PARTITION BY seller_state),0),2) AS share_pct
 FROM seller_sales)
SELECT * FROM ranked WHERE rn<=3 ORDER BY seller_state,rn;
-- Группировка с итогами по штату и общим итогом.
SELECT c.customer_state,o.order_status,count(*) AS orders_count,
 GROUPING(c.customer_state) AS total_state,GROUPING(o.order_status) AS total_status
FROM olist.orders o JOIN olist.customers c USING(customer_id)
GROUP BY GROUPING SETS ((c.customer_state,o.order_status),(c.customer_state),())
ORDER BY total_state,c.customer_state,total_status,o.order_status;
