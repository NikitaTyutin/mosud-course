-- Нормализовали отношение обращений через функциональные зависимости и декомпозицию.
\set ON_ERROR_STOP on
BEGIN;
DROP TABLE IF EXISTS lab.nf_5_message,lab.nf_5_ticket,
 lab.nf_5_customer,lab.nf_5_status;
CREATE TABLE lab.nf_5_customer (
 customer_id text PRIMARY KEY,customer_city text NOT NULL);
CREATE TABLE lab.nf_5_status (
 status_code text PRIMARY KEY,status_name text NOT NULL UNIQUE);
CREATE TABLE lab.nf_5_ticket (
 ticket_id int PRIMARY KEY,order_id text NOT NULL,
 customer_id text NOT NULL REFERENCES lab.nf_5_customer(customer_id),
 status_code text NOT NULL REFERENCES lab.nf_5_status(status_code));
CREATE TABLE lab.nf_5_message (
 message_id int PRIMARY KEY,ticket_id int NOT NULL REFERENCES lab.nf_5_ticket(ticket_id),
 message_text text NOT NULL);
-- Условные учебные строки, исходные данные Olist не изменяются.
INSERT INTO lab.nf_5_customer VALUES ('C1','São Paulo'),('C2','Rio de Janeiro');
INSERT INTO lab.nf_5_status VALUES ('O','Открыто'),('R','Решено');
INSERT INTO lab.nf_5_ticket VALUES (1,'O1','C1','O'),(2,'O2','C1','O'),(3,'O3','C2','R');
INSERT INTO lab.nf_5_message VALUES
 (101,1,'Где заказ?'),(102,1,'Уточните статус'),(103,2,'Нужна помощь'),(104,3,'Спасибо');
-- Соединение восстанавливает четыре строки исходного отношения.
SELECT t.ticket_id,t.order_id,c.customer_id,c.customer_city,
       s.status_code,s.status_name,m.message_id,m.message_text
FROM lab.nf_5_message m JOIN lab.nf_5_ticket t USING(ticket_id)
JOIN lab.nf_5_customer c USING(customer_id) JOIN lab.nf_5_status s USING(status_code)
ORDER BY m.message_id;
-- Справочное значение хранится один раз, хотя использовано в нескольких обращениях.
SELECT status_code,status_name FROM lab.nf_5_status ORDER BY status_code;
UPDATE lab.nf_5_status SET status_name='Принято в работу' WHERE status_code='O';
SELECT t.ticket_id,s.status_name FROM lab.nf_5_ticket t
JOIN lab.nf_5_status s USING(status_code) ORDER BY t.ticket_id;
COMMIT;
