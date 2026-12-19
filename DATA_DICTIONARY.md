# Словарь полей — база pm11_v15 («Магазин лыжной экипировки»)

PK — первичный ключ; FK — внешний ключ. Полные типы и ограничения — в `sql/01_schema.sql`.

| Таблица | Поля и ограничения |
| --- | --- |
| category | category_id — PK; name — уникальное непустое название |
| subcategory | subcategory_id — PK; category_id — FK category (RESTRICT); name; UNIQUE(category_id, name) |
| manufacturer | manufacturer_id — PK; name — уникальное название |
| size | size_id — PK; label — уникальная строковая маркировка (в варианте 42 и 43) |
| product | product_id — PK; subcategory_id, manufacturer_id — FK (RESTRICT); name; image_path; description; composition; price DECIMAL(12,2) > 0 — текущая цена; UNIQUE(name, manufacturer_id) |
| stock_item | item_id — PK; product_id, size_id — FK (RESTRICT); available INT ≥ 0; UNIQUE(product_id, size_id) |
| app_role | role_id — PK; name — уникальное название роли исходной системы (не учётная запись СУБД) |
| customer | customer_id — PK; login — уникальный; last_name, first_name; patronymic (пустая строка, если нет); role_id — FK app_role (RESTRICT) |
| sales_order | order_id — PK (номер из источника); customer_id — FK customer (RESTRICT); ordered_at DATETIME |
| order_line | PK (order_id, item_id); order_id — FK sales_order (CASCADE), item_id — FK stock_item (RESTRICT); quantity INT > 0; unit_price DECIMAL(12,2) > 0 — цена покупки |
| stg_products, stg_sizes, stg_stock, stg_users, stg_orders | Поля CSV как TEXT; source_file — имя файла; source_row — номер записи (с 2), PK |
| import_issue | source_file, source_row, issue_code — PK; reason; disposition (по умолчанию «отклонено»); old_value, new_value |

## Нормализация (3НФ)

Категория, подкатегория, производитель, размер и роль вынесены в справочники, поэтому не дублируются текстом. Остаток зависит от пары «модель + размер», поэтому хранится в `stock_item`, а не в `product`. Клиент вынесен из заказа, заголовок (`sales_order`) отделён от строк (`order_line`). Сумма заказа не хранится — вычисляется как SUM(quantity * unit_price).

## Правила удаления

RESTRICT защищает справочники, модели, позиции и клиентов, на которые есть ссылки. CASCADE действует только от заголовка заказа к его строкам и не возвращает остатки.

## Текущая и историческая цена

Текущая цена — `product.price`. Цена покупки — `order_line.unit_price`; изменение прайса не пересчитывает старые заказы.
