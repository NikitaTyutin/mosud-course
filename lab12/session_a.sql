-- Сеанс A: пошаговые эксперименты с транзакциями и блокировками.
-- Не запускать файл целиком; выполнять блоки по очереди в двух сеансах.
-- Выполнять блоки по номерам согласно отчёту, не запускать весь файл подряд.
SELECT pg_backend_pid();
-- 1A: потерянное обновление, начать до 1B.
UPDATE lab.inventory SET qty=10 WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
BEGIN;
SELECT qty FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
-- После чтения 1B:
UPDATE lab.inventory SET qty=9 WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
COMMIT;
-- После записи 1B:
SELECT qty FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
-- 2A: блокировка, B начинает SELECT FOR UPDATE до COMMIT.
UPDATE lab.inventory SET qty=10 WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
BEGIN;
SELECT qty FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory) FOR UPDATE;
UPDATE lab.inventory SET qty=qty-1 WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
-- После того как B заблокирован:
COMMIT;
-- 3A: READ COMMITTED; B выполняет 3B между двумя SELECT.
UPDATE lab.inventory SET qty=10 WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT qty FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
-- Запустить 3B и дождаться COMMIT.
SELECT qty FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
COMMIT;
-- 4A: REPEATABLE READ; B выполняет 4B между SELECT.
UPDATE lab.inventory SET qty=10 WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT qty FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
-- Запустить 4B и дождаться COMMIT.
SELECT qty FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory);
COMMIT;
-- 5A: фантом, B вставляет между COUNT.
DELETE FROM lab.inventory_movements;
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT count(*) FROM lab.inventory_movements WHERE delta<0;
-- Запустить 5B.
SELECT count(*) FROM lab.inventory_movements WHERE delta<0;
COMMIT;
-- 6A: взаимная блокировка, сначала блокируем первый товар.
BEGIN;
SELECT * FROM lab.inventory WHERE product_id=(SELECT min(product_id) FROM lab.inventory) FOR UPDATE;
-- После первой блокировки 6B запустить следующую команду (ожидает):
SELECT * FROM lab.inventory WHERE product_id=(SELECT max(product_id) FROM lab.inventory) FOR UPDATE;
-- После второй команды B зафиксировать сообщение об ошибке, если она в A.
ROLLBACK;
-- После завершения B восстановить исходные данные:
UPDATE lab.inventory SET qty=10,version=0;
DELETE FROM lab.inventory_movements;
