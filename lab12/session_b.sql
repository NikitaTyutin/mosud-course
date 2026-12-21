-- Сеанс B: пошаговые эксперименты с транзакциями и блокировками.
-- Не запускать файл целиком; выполнять блоки по очереди в двух сеансах.
-- Выполнять блоки по номерам согласно отчёту.
SELECT pg_backend_pid();
-- 1B: прочитать до UPDATE 1A.
BEGIN;
SELECT qty FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
-- После COMMIT 1A записать вычисленную ранее константу 9:
UPDATE lab.inventory SET qty=9 WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
COMMIT;
-- 2B: запуск SELECT после блокировки 2A; ждёт COMMIT A.
BEGIN;
SELECT qty FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory) FOR UPDATE;
-- После снятия блокировки считывается 9:
UPDATE lab.inventory SET qty=qty-1 WHERE product_id=(SELECT min(product_id) FROM lab.inventory) AND qty>0;
COMMIT;
-- 3B: после первого SELECT 3A.
BEGIN;
UPDATE lab.inventory SET qty=8 WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
COMMIT;
-- 4B: после первого SELECT 4A.
BEGIN;
UPDATE lab.inventory SET qty=8 WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
COMMIT;
-- 5B: после первого COUNT 5A.
BEGIN;
INSERT INTO lab.inventory_movements(product_id,delta)
SELECT min(product_id),-1 FROM lab.inventory;
COMMIT;
-- 6B: после первой блокировки A блокируем второй товар.
BEGIN;
SELECT * FROM lab.inventory WHERE product_id=(SELECT max(product_id) FROM lab.inventory) FOR UPDATE;
-- Когда A ожидает второй товар, запросить первый:
SELECT * FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory) FOR UPDATE;
-- Один сеанс получит SQLSTATE 40P01, deadlock detected.
ROLLBACK;
