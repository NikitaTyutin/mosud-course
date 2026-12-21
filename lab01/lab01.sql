-- 1. Создание схем и таблиц.
\set ON_ERROR_STOP on
CREATE SCHEMA IF NOT EXISTS olist;
CREATE SCHEMA IF NOT EXISTS lab;

CREATE TABLE olist.customers (
    customer_id text NOT NULL,
    customer_unique_id text,
    customer_zip_code_prefix integer,
    customer_city text,
    customer_state text
);

CREATE TABLE olist.geolocation (
    geolocation_zip_code_prefix integer,
    geolocation_lat numeric(12,8),
    geolocation_lng numeric(12,8),
    geolocation_city text,
    geolocation_state text
);

CREATE TABLE olist.orders (
    order_id text NOT NULL,
    customer_id text NOT NULL,
    order_status text,
    order_purchase_timestamp timestamp,
    order_approved_at timestamp,
    order_delivered_carrier_date timestamp,
    order_delivered_customer_date timestamp,
    order_estimated_delivery_date timestamp
);

CREATE TABLE olist.order_items (
    order_id text NOT NULL,
    order_item_id integer NOT NULL,
    product_id text NOT NULL,
    seller_id text NOT NULL,
    shipping_limit_date timestamp,
    price numeric(10,2),
    freight_value numeric(10,2)
);

CREATE TABLE olist.order_payments (
    order_id text NOT NULL,
    payment_sequential integer NOT NULL,
    payment_type text,
    payment_installments integer,
    payment_value numeric(10,2)
);

CREATE TABLE olist.order_reviews (
    review_id text NOT NULL,
    order_id text NOT NULL,
    review_score smallint,
    review_comment_title text,
    review_comment_message text,
    review_creation_date timestamp,
    review_answer_timestamp timestamp
);

CREATE TABLE olist.products (
    product_id text NOT NULL,
    product_category_name text,
    product_name_lenght integer,
    product_description_lenght integer,
    product_photos_qty integer,
    product_weight_g integer,
    product_length_cm integer,
    product_height_cm integer,
    product_width_cm integer
);

CREATE TABLE olist.sellers (
    seller_id text NOT NULL,
    seller_zip_code_prefix integer,
    seller_city text,
    seller_state text
);

CREATE TABLE olist.product_category_name_translation (
    product_category_name text NOT NULL,
    product_category_name_english text
);

-- 2. Загрузка девяти CSV.
\set ON_ERROR_STOP on
\copy olist.customers FROM 'data/olist/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy olist.orders FROM 'data/olist/olist_orders_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy olist.order_items FROM 'data/olist/olist_order_items_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy olist.order_payments FROM 'data/olist/olist_order_payments_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy olist.order_reviews FROM 'data/olist/olist_order_reviews_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy olist.products FROM 'data/olist/olist_products_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy olist.sellers FROM 'data/olist/olist_sellers_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy olist.geolocation FROM 'data/olist/olist_geolocation_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');
\copy olist.product_category_name_translation FROM 'data/olist/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- 3. Контроль строк, NULL, дублей и ссылочной целостности.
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

-- Сбор статистики всех исходных таблиц.
ANALYZE olist.customers;
ANALYZE olist.orders;
ANALYZE olist.order_items;
ANALYZE olist.order_payments;
ANALYZE olist.order_reviews;
ANALYZE olist.products;
ANALYZE olist.sellers;
ANALYZE olist.geolocation;
ANALYZE olist.product_category_name_translation;

-- 4. Добавление PK/FK. Если проверка выше показывает ошибки, исправьте исходные данные.
\set ON_ERROR_STOP on
BEGIN;
ALTER TABLE olist.customers ADD CONSTRAINT pk_customers PRIMARY KEY (customer_id);
ALTER TABLE olist.orders ADD CONSTRAINT pk_orders PRIMARY KEY (order_id);
ALTER TABLE olist.products ADD CONSTRAINT pk_products PRIMARY KEY (product_id);
ALTER TABLE olist.sellers ADD CONSTRAINT pk_sellers PRIMARY KEY (seller_id);
ALTER TABLE olist.product_category_name_translation
    ADD CONSTRAINT pk_category_translation PRIMARY KEY (product_category_name);
ALTER TABLE olist.order_items
    ADD CONSTRAINT pk_order_items PRIMARY KEY (order_id, order_item_id);
ALTER TABLE olist.order_payments
    ADD CONSTRAINT pk_order_payments PRIMARY KEY (order_id, payment_sequential);
ALTER TABLE olist.order_reviews
    ADD CONSTRAINT pk_order_reviews PRIMARY KEY (review_id, order_id);

ALTER TABLE olist.orders ADD CONSTRAINT fk_orders_customer
    FOREIGN KEY (customer_id) REFERENCES olist.customers(customer_id);
ALTER TABLE olist.order_items ADD CONSTRAINT fk_items_order
    FOREIGN KEY (order_id) REFERENCES olist.orders(order_id);
ALTER TABLE olist.order_items ADD CONSTRAINT fk_items_product
    FOREIGN KEY (product_id) REFERENCES olist.products(product_id);
ALTER TABLE olist.order_items ADD CONSTRAINT fk_items_seller
    FOREIGN KEY (seller_id) REFERENCES olist.sellers(seller_id);
ALTER TABLE olist.order_payments ADD CONSTRAINT fk_payments_order
    FOREIGN KEY (order_id) REFERENCES olist.orders(order_id);
ALTER TABLE olist.order_reviews ADD CONSTRAINT fk_reviews_order
    FOREIGN KEY (order_id) REFERENCES olist.orders(order_id);
COMMIT;

-- 5. Обновление статистики после добавления ограничений.
ANALYZE olist.customers;
ANALYZE olist.orders;
ANALYZE olist.order_items;
ANALYZE olist.order_payments;
ANALYZE olist.order_reviews;
ANALYZE olist.products;
ANALYZE olist.sellers;
ANALYZE olist.geolocation;
ANALYZE olist.product_category_name_translation;
