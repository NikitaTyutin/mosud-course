-- Исследовали NULL, агрегаты, NOT IN, NOT EXISTS и качество исходных данных.
\set ON_ERROR_STOP on
-- Профилирование orders.
SELECT count(*) AS total,
    count(*) FILTER (WHERE order_status IS NULL) AS null_1_order_status,
    count(*) FILTER (WHERE order_purchase_timestamp IS NULL) AS null_2_order_purchase_timestamp,
    count(*) FILTER (WHERE order_approved_at IS NULL) AS null_3_order_approved_at,
    count(*) FILTER (WHERE order_delivered_carrier_date IS NULL) AS null_4_order_delivered_carrier_date,
    count(*) FILTER (WHERE order_delivered_customer_date IS NULL) AS null_5_order_delivered_customer_date,
    count(*) FILTER (WHERE order_estimated_delivery_date IS NULL) AS null_6_order_estimated_delivery_date
FROM olist.orders;

-- Профилирование products.
SELECT count(*) AS total,
    count(*) FILTER (WHERE product_category_name IS NULL) AS null_1_product_category_name,
    count(*) FILTER (WHERE product_name_lenght IS NULL) AS null_2_product_name_lenght,
    count(*) FILTER (WHERE product_description_lenght IS NULL) AS null_3_product_description_lenght,
    count(*) FILTER (WHERE product_photos_qty IS NULL) AS null_4_product_photos_qty,
    count(*) FILTER (WHERE product_weight_g IS NULL) AS null_5_product_weight_g,
    count(*) FILTER (WHERE product_length_cm IS NULL) AS null_6_product_length_cm,
    count(*) FILTER (WHERE product_height_cm IS NULL) AS null_7_product_height_cm,
    count(*) FILTER (WHERE product_width_cm IS NULL) AS null_8_product_width_cm
FROM olist.products;

-- Профилирование order_reviews.
SELECT count(*) AS total,
    count(*) FILTER (WHERE review_score IS NULL) AS null_1_review_score,
    count(*) FILTER (WHERE review_comment_title IS NULL) AS null_2_review_comment_title,
    count(*) FILTER (WHERE review_comment_message IS NULL) AS null_3_review_comment_message,
    count(*) FILTER (WHERE review_creation_date IS NULL) AS null_4_review_creation_date,
    count(*) FILTER (WHERE review_answer_timestamp IS NULL) AS null_5_review_answer_timestamp
FROM olist.order_reviews;

-- COUNT(*) учитывает все строки, COUNT(поле) только известные значения.
SELECT count(*) AS total,
       count(order_delivered_customer_date) AS with_date
FROM olist.orders;
-- Оба ошибочных сравнения не сохраняют строк в WHERE.
SELECT count(*) FROM olist.orders WHERE order_delivered_customer_date = NULL;
SELECT count(*) FROM olist.orders WHERE order_delivered_customer_date <> NULL;
SELECT count(*) FROM olist.orders WHERE order_delivered_customer_date IS NULL;
SELECT count(*) FROM olist.orders WHERE order_delivered_customer_date IS NOT NULL;
SELECT NULL::int IS DISTINCT FROM 1 AS different,
       NULL::int IS DISTINCT FROM NULL::int AS both_null;
DROP TABLE IF EXISTS pg_temp.temp_ids;
CREATE TEMP TABLE temp_ids(id text);
INSERT INTO temp_ids SELECT order_id FROM olist.orders ORDER BY order_id LIMIT 1;
INSERT INTO temp_ids VALUES (NULL);
SELECT count(*) AS not_in_count FROM olist.orders o
WHERE o.order_id NOT IN (SELECT id FROM temp_ids);
SELECT count(*) AS not_exists_count FROM olist.orders o
WHERE NOT EXISTS (SELECT 1 FROM temp_ids t WHERE t.id=o.order_id);
-- Фильтр ON сохраняет все заказы; WHERE отбрасывает строки без подходящего отзыва.
SELECT count(DISTINCT o.order_id) AS order_count
FROM olist.orders o LEFT JOIN olist.order_reviews r
  ON r.order_id=o.order_id AND r.review_score>=4;
SELECT count(DISTINCT o.order_id) AS order_count
FROM olist.orders o LEFT JOIN olist.order_reviews r ON r.order_id=o.order_id
WHERE r.review_score>=4;
SELECT review_id, COALESCE(review_comment_message,'Нет комментария') AS comment
FROM olist.order_reviews ORDER BY review_id LIMIT 10;
SELECT 10.0/NULLIF(0,0) AS safe_division;
-- Профиль качества, проценты.
SELECT 'Заказы без фактической даты' AS metric,
       count(*) FILTER (WHERE order_delivered_customer_date IS NULL) AS missing,
       count(*) AS total,
       round(100.0*count(*) FILTER (WHERE order_delivered_customer_date IS NULL)
             /NULLIF(count(*),0),2) AS pct
FROM olist.orders
UNION ALL
SELECT 'Товары без категории',
       count(*) FILTER (WHERE product_category_name IS NULL),count(*),
       round(100.0*count(*) FILTER (WHERE product_category_name IS NULL)
             /NULLIF(count(*),0),2)
FROM olist.products
UNION ALL
SELECT 'Отзывы без текста',
       count(*) FILTER (WHERE review_comment_message IS NULL),count(*),
       round(100.0*count(*) FILTER (WHERE review_comment_message IS NULL)
             /NULLIF(count(*),0),2)
FROM olist.order_reviews;
DROP TABLE temp_ids;
