-- Контроль числа строк, NULL, дублей и ссылочной целостности.
\set ON_ERROR_STOP on
SELECT 'customers' AS table_name, count(*) AS rows FROM olist.customers
UNION ALL
SELECT 'orders' AS table_name, count(*) AS rows FROM olist.orders
UNION ALL
SELECT 'order_items' AS table_name, count(*) AS rows FROM olist.order_items
UNION ALL
SELECT 'order_payments' AS table_name, count(*) AS rows FROM olist.order_payments
UNION ALL
SELECT 'order_reviews' AS table_name, count(*) AS rows FROM olist.order_reviews
UNION ALL
SELECT 'products' AS table_name, count(*) AS rows FROM olist.products
UNION ALL
SELECT 'sellers' AS table_name, count(*) AS rows FROM olist.sellers
UNION ALL
SELECT 'geolocation' AS table_name, count(*) AS rows FROM olist.geolocation
UNION ALL
SELECT 'product_category_name_translation' AS table_name, count(*) AS rows FROM olist.product_category_name_translation;

-- NULL в обязательных ключевых полях.
SELECT 'customers' AS tab, 'customer_id' AS col, count(*) FILTER (WHERE customer_id IS NULL) AS nulls FROM olist.customers
UNION ALL
SELECT 'orders' AS tab, 'order_id' AS col, count(*) FILTER (WHERE order_id IS NULL) AS nulls FROM olist.orders
UNION ALL
SELECT 'orders' AS tab, 'customer_id' AS col, count(*) FILTER (WHERE customer_id IS NULL) AS nulls FROM olist.orders
UNION ALL
SELECT 'order_items' AS tab, 'order_id' AS col, count(*) FILTER (WHERE order_id IS NULL) AS nulls FROM olist.order_items
UNION ALL
SELECT 'order_items' AS tab, 'order_item_id' AS col, count(*) FILTER (WHERE order_item_id IS NULL) AS nulls FROM olist.order_items
UNION ALL
SELECT 'order_items' AS tab, 'product_id' AS col, count(*) FILTER (WHERE product_id IS NULL) AS nulls FROM olist.order_items
UNION ALL
SELECT 'order_items' AS tab, 'seller_id' AS col, count(*) FILTER (WHERE seller_id IS NULL) AS nulls FROM olist.order_items
UNION ALL
SELECT 'order_payments' AS tab, 'order_id' AS col, count(*) FILTER (WHERE order_id IS NULL) AS nulls FROM olist.order_payments
UNION ALL
SELECT 'order_payments' AS tab, 'payment_sequential' AS col, count(*) FILTER (WHERE payment_sequential IS NULL) AS nulls FROM olist.order_payments
UNION ALL
SELECT 'order_reviews' AS tab, 'review_id' AS col, count(*) FILTER (WHERE review_id IS NULL) AS nulls FROM olist.order_reviews
UNION ALL
SELECT 'order_reviews' AS tab, 'order_id' AS col, count(*) FILTER (WHERE order_id IS NULL) AS nulls FROM olist.order_reviews
UNION ALL
SELECT 'products' AS tab, 'product_id' AS col, count(*) FILTER (WHERE product_id IS NULL) AS nulls FROM olist.products
UNION ALL
SELECT 'sellers' AS tab, 'seller_id' AS col, count(*) FILTER (WHERE seller_id IS NULL) AS nulls FROM olist.sellers
UNION ALL
SELECT 'product_category_name_translation' AS tab, 'product_category_name' AS col, count(*) FILTER (WHERE product_category_name IS NULL) AS nulls FROM olist.product_category_name_translation;

-- Повторы потенциальных первичных ключей.
SELECT 'customers' AS tab, count(*) AS duplicate_keys FROM (SELECT customer_id FROM olist.customers GROUP BY customer_id HAVING count(*)>1) q
UNION ALL
SELECT 'orders' AS tab, count(*) AS duplicate_keys FROM (SELECT order_id FROM olist.orders GROUP BY order_id HAVING count(*)>1) q
UNION ALL
SELECT 'order_items' AS tab, count(*) AS duplicate_keys FROM (SELECT order_id, order_item_id FROM olist.order_items GROUP BY order_id, order_item_id HAVING count(*)>1) q
UNION ALL
SELECT 'order_payments' AS tab, count(*) AS duplicate_keys FROM (SELECT order_id, payment_sequential FROM olist.order_payments GROUP BY order_id, payment_sequential HAVING count(*)>1) q
UNION ALL
SELECT 'order_reviews' AS tab, count(*) AS duplicate_keys FROM (SELECT review_id, order_id FROM olist.order_reviews GROUP BY review_id, order_id HAVING count(*)>1) q
UNION ALL
SELECT 'products' AS tab, count(*) AS duplicate_keys FROM (SELECT product_id FROM olist.products GROUP BY product_id HAVING count(*)>1) q
UNION ALL
SELECT 'sellers' AS tab, count(*) AS duplicate_keys FROM (SELECT seller_id FROM olist.sellers GROUP BY seller_id HAVING count(*)>1) q
UNION ALL
SELECT 'product_category_name_translation' AS tab, count(*) AS duplicate_keys FROM (SELECT product_category_name FROM olist.product_category_name_translation GROUP BY product_category_name HAVING count(*)>1) q;

-- Осиротевшие ссылки.
SELECT 'orders.customer_id' AS ref, count(*) AS orphans FROM olist.orders x LEFT JOIN olist.customers y ON x.customer_id=y.customer_id WHERE x.customer_id IS NOT NULL AND y.customer_id IS NULL
UNION ALL
SELECT 'order_items.order_id' AS ref, count(*) AS orphans FROM olist.order_items x LEFT JOIN olist.orders y ON x.order_id=y.order_id WHERE x.order_id IS NOT NULL AND y.order_id IS NULL
UNION ALL
SELECT 'order_items.product_id' AS ref, count(*) AS orphans FROM olist.order_items x LEFT JOIN olist.products y ON x.product_id=y.product_id WHERE x.product_id IS NOT NULL AND y.product_id IS NULL
UNION ALL
SELECT 'order_items.seller_id' AS ref, count(*) AS orphans FROM olist.order_items x LEFT JOIN olist.sellers y ON x.seller_id=y.seller_id WHERE x.seller_id IS NOT NULL AND y.seller_id IS NULL
UNION ALL
SELECT 'order_payments.order_id' AS ref, count(*) AS orphans FROM olist.order_payments x LEFT JOIN olist.orders y ON x.order_id=y.order_id WHERE x.order_id IS NOT NULL AND y.order_id IS NULL
UNION ALL
SELECT 'order_reviews.order_id' AS ref, count(*) AS orphans FROM olist.order_reviews x LEFT JOIN olist.orders y ON x.order_id=y.order_id WHERE x.order_id IS NOT NULL AND y.order_id IS NULL;
