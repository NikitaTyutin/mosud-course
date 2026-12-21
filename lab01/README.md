# ПР1. Развёртывание PostgreSQL и загрузка Olist

- PostgreSQL 17 (локальная установка Windows); сервер 127.0.0.1, порт 5432, база olist, роль postgres. Пароль вводится локально и в Git не хранится.
- Скачайте девять CSV [Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (CC BY-NC-SA 4.0), поместите в data/olist относительно корня репозитория.
- В SQL Shell подключитесь к новой пустой базе olist, укажите корень репозитория командой `\cd 'C:/mosud-course'` и выполните `\i 'lab01/lab01.sql'`.
- `lab01.sql` создаёт таблицы, импортирует CSV через `\copy`, проверяет целостность, добавляет PK/FK и выполняет ANALYZE. `schema.sql` — самостоятельный DDL таблиц и ключей (не запускайте его перед lab01.sql).
- `check.sql` — повторяемый набор проверок для уже загруженной базы: `\i 'lab01/check.sql'`.
- Число строк по исходным CSV: customers 99 441; orders 99 441; order_items 112 650; order_payments 103 886; order_reviews 99 224; products 32 951; sellers 3 095; geolocation 1 000 163; product_category_name_translation 71.
- Числа получены из исходных CSV; после выполнения check.sql необходимо сверить и подтвердить фактическое число строк в PostgreSQL. Вторичные индексы не создаются.
