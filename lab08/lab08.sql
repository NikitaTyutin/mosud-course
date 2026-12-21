-- Спроектировали систему поддержки: обращения, сообщения, история статусов и ограничения.
\set ON_ERROR_STOP on
BEGIN;
DROP TABLE IF EXISTS lab.ticket_status_history,lab.ticket_messages,lab.support_tickets;
CREATE TABLE lab.support_tickets (
 ticket_id bigint GENERATED ALWAYS AS IDENTITY CONSTRAINT pk_support_tickets PRIMARY KEY,
 order_id text NOT NULL CONSTRAINT fk_ticket_order REFERENCES olist.orders(order_id),
 subject text NOT NULL CONSTRAINT ck_ticket_subject CHECK(btrim(subject)<>''),
 priority smallint NOT NULL CONSTRAINT ck_ticket_priority CHECK(priority BETWEEN 1 AND 3),
 created_at timestamp NOT NULL,
 CONSTRAINT uq_ticket_order_subject UNIQUE(order_id,subject));
CREATE TABLE lab.ticket_messages (
 message_id bigint GENERATED ALWAYS AS IDENTITY CONSTRAINT pk_ticket_messages PRIMARY KEY,
 ticket_id bigint NOT NULL CONSTRAINT fk_message_ticket
 REFERENCES lab.support_tickets(ticket_id) ON DELETE CASCADE,
 sender_role text NOT NULL,
 sender_customer_id text CONSTRAINT fk_message_customer REFERENCES olist.customers(customer_id),
 message_text text NOT NULL CONSTRAINT ck_message_text CHECK(btrim(message_text)<>''),
 created_at timestamp NOT NULL,
 CONSTRAINT ck_message_sender CHECK(
   (sender_role='customer' AND sender_customer_id IS NOT NULL)
   OR (sender_role='support' AND sender_customer_id IS NULL)));
CREATE TABLE lab.ticket_status_history (
 history_id bigint GENERATED ALWAYS AS IDENTITY CONSTRAINT pk_ticket_history PRIMARY KEY,
 ticket_id bigint NOT NULL CONSTRAINT fk_history_ticket
 REFERENCES lab.support_tickets(ticket_id) ON DELETE CASCADE,
 status_code text NOT NULL CONSTRAINT ck_ticket_status
 CHECK(status_code IN ('open','in_progress','resolved','closed')),
 changed_at timestamp NOT NULL,
 CONSTRAINT uq_ticket_status_time UNIQUE(ticket_id,changed_at));
-- Пять обращений по существующим заказам.
INSERT INTO lab.support_tickets(order_id,subject,priority,created_at)
SELECT order_id,'Вопрос по заказу',1,
 coalesce(order_purchase_timestamp,TIMESTAMP '2018-01-01')+interval '1 day'
FROM olist.orders ORDER BY order_id LIMIT 5;
-- Пять сообщений отправлены реальными клиентами этих заказов.
INSERT INTO lab.ticket_messages(ticket_id,sender_role,sender_customer_id,message_text,created_at)
SELECT t.ticket_id,'customer',o.customer_id,'Прошу уточнить состояние заказа',
 t.created_at
FROM lab.support_tickets t JOIN olist.orders o USING(order_id);
-- Начальный статус каждого обращения.
INSERT INTO lab.ticket_status_history(ticket_id,status_code,changed_at)
SELECT ticket_id,'open',created_at FROM lab.support_tickets;
-- Отрицательные тесты (выполнять отдельно и откатывать).
-- UPDATE lab.support_tickets SET priority=5; -- ck_ticket_priority
-- UPDATE lab.ticket_messages SET message_text=''; -- ck_message_text
-- UPDATE lab.ticket_messages SET sender_customer_id=NULL; -- ck_message_sender
-- UPDATE lab.ticket_status_history SET status_code='unknown'; -- ck_ticket_status
-- Запрос каталога ограничений.
SELECT table_name,constraint_name,constraint_type FROM information_schema.table_constraints
WHERE table_schema='lab' AND table_name IN
 ('support_tickets','ticket_messages','ticket_status_history')
ORDER BY table_name,constraint_type,constraint_name;
SELECT 'support_tickets' AS tab,count(*) FROM lab.support_tickets
UNION ALL SELECT 'ticket_messages',count(*) FROM lab.ticket_messages
UNION ALL SELECT 'ticket_status_history',count(*) FROM lab.ticket_status_history;
-- Текущий статус выводится из последнего события, не дублируется.
SELECT t.ticket_id,t.order_id,t.subject,h.status_code
FROM lab.support_tickets t
LEFT JOIN LATERAL (
 SELECT status_code FROM lab.ticket_status_history h WHERE h.ticket_id=t.ticket_id
 ORDER BY changed_at DESC,history_id DESC LIMIT 1) h ON true
ORDER BY t.ticket_id;
COMMIT;
