# ПР9. Функциональные зависимости и нормализация

Тютин Н. С. • ИНБО-22-23 • вариант 5.

## Запуск
После ПР1 подключись к БД olist через psql, укажи корень репозитория и выполни:

`\i 'lab09/lab09.sql'`

## Функциональные зависимости
Исходное отношение ticket_flat(ticket_id, order_id, customer_id, customer_city, status_code, status_name, message_id, message_text).

- ticket_id → order_id, customer_id, status_code.
- customer_id → customer_city.
- status_code → status_name.
- message_id → ticket_id, message_text.

Замыкания (по заданным ФЗ):
- {customer_id}+ = {customer_id, customer_city};
- {status_code}+ = {status_code, status_name};
- {ticket_id}+ = {ticket_id, order_id, customer_id, customer_city, status_code, status_name};
- {message_id}+ = все восемь атрибутов отношения.

Потенциальный ключ — message_id: он определяет все поля и не имеет меньшего непустого подмножества. Частичных зависимостей от составного ключа в этой модели нет; транзитивные зависимости возникают через ticket_id, customer_id, status_code. Повторение города, статуса и сведений об обращении вызывает аномалии вставки, удаления и обновления.

## Декомпозиция до 3НФ / НФБК
| Отношение | Ключ | Атрибуты |
|---|---|---|
| nf_5_customer | customer_id | customer_city |
| nf_5_status | status_code | status_name |
| nf_5_ticket | ticket_id | order_id, customer_id (FK), status_code (FK) |
| nf_5_message | message_id | ticket_id (FK), message_text |

1НФ: значения атомарны. 2НФ: ключ message_id простой, частичных зависимостей нет. Переход к 3НФ: выделяем определяемые ticket_id, customer_id и status_code факты в отдельные таблицы. По заданным ФЗ каждый нетривиальный детерминант в декомпозированных отношениях является ключом (НФБК). Все заданные зависимости сохраняются внутри таблиц, соединение по ключам с внешними ссылками восстанавливает исходное отношение без ложных комбинаций. Скрипт демонстрирует восстановление четырёх строк и изменение единственного справочного значения статуса для нескольких обращений.
