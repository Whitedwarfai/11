# ПМ.11 — база данных «Магазин лыжной экипировки» (вариант 15)

Собственная БД: **pm11_v15** (utf8mb4_bin). Проверочная копия: pm11_check_v15. Проверка чистого развёртывания: pm11_restore_v15.

## Состав
- `sql/` — 01_schema.sql, 02_staging.sql, 03_import.sql, 04_queries.sql, 09_checks.sql;
- `data/variant-15/` — пять исходных CSV и context.json без изменений;
- `er/ER.pdf` — предметные таблицы, ключи и связи;
- `docs/` — DATA_DICTIONARY.md, INPUT_MAPPING.md, HANDOFF.md;
- `checks/` — control.json, rejections-before.csv, import-issues.csv;
- «Отчет о выполнении.docx» — отчёт со ссылкой на репозиторий.

## Чистое развёртывание (phpMyAdmin, XAMPP)
1. Создать БД `pm11_v15` с сравнением `utf8mb4_bin`.
2. Вкладка SQL: выполнить `sql/01_schema.sql`, затем `sql/02_staging.sql` — по одному разу.
3. Для каждой stg_таблицы: Импорт → CSV, UTF-8, «Пропустить число запросов» = 1, разделитель «,», обрамление «"»; названия столбцов указать явно (без source_file и source_row):
   - stg_products ← products.csv: `category,subcategory,image_path,name,manufacturer,description,composition,price`
   - stg_sizes ← sizes.csv: `label`
   - stg_stock ← stock.csv: `name,manufacturer,size,available`
   - stg_users ← users.csv: `last_name,first_name,patronymic,login,role`
   - stg_orders ← orders.csv: `order_id,ordered_at,full_name,category,name,manufacturer,size,quantity,unit_price`
4. Проверить числа: 5, 2, 10, 2, 1 строк; first_row = 2; ожидаемая сумма остатков 19.
5. Импорт → файл `sql/03_import.sql` (SQL, UTF-8, пропуск 0, частичный импорт выключен, проверка внешних ключей включена). Файл создаёт процедуру `import_checked()` и вызывает её.
6. При ошибке `#1644 Import rejected` открыть `SELECT * FROM import_issue`, исправить данные в stg_таблицах (исходные CSV не менять) и снова выполнить `CALL import_checked();`. Повторный вызов в заполненной БД отклоняется.
7. Выполнить `sql/04_queries.sql` (представления catalog и order_totals и контрольные запросы).
8. Сверить результат с `checks/control.json`: 5 моделей, 2 маркировки, 10 позиций, 2 клиента, 1 заказ, 1 строка, остатки 19, история 115.00.

Проверочные опыты (`sql/09_checks.sql`) выполнять только в `pm11_check_v15`. Подробнее — `docs/HANDOFF.md`.
