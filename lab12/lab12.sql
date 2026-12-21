-- Подготовили учебный склад и проверку атомарного уменьшения остатка в транзакции.
\set ON_ERROR_STOP on
-- Подготовка только учебной схемы.
BEGIN;
DROP TABLE IF EXISTS lab.inventory_movements,lab.inventory;
CREATE TABLE lab.inventory (
 product_id text PRIMARY KEY REFERENCES olist.products(product_id),
 qty integer NOT NULL CHECK(qty>=0),version integer NOT NULL DEFAULT 0);
INSERT INTO lab.inventory(product_id,qty)
SELECT product_id,10 FROM olist.order_items GROUP BY product_id
ORDER BY count(*) DESC,product_id LIMIT 100;
CREATE TABLE lab.inventory_movements (
 movement_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 product_id text NOT NULL REFERENCES lab.inventory(product_id),
 delta integer NOT NULL CHECK(delta<>0),
 created_at timestamp NOT NULL DEFAULT current_timestamp);
COMMIT;
-- Атомарное резервирование демонстрируется с откатом.
BEGIN;
UPDATE lab.inventory SET qty=qty-1,version=version+1
WHERE product_id=(SELECT min(product_id) FROM lab.inventory) AND qty>0
RETURNING product_id,qty,version;
ROLLBACK;
