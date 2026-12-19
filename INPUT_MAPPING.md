# Карта источников — вариант 15, «Магазин лыжной экипировки»

Исходные данные: `data/variant-15` (пять CSV и context.json). Файлы не изменялись и загружены как есть: UTF-8, запятая, двойные кавычки, десятичная точка. `source_row = 2` — первая запись после заголовка.

| Файл | Записей | source_row | Промежуточная таблица | Таблицы назначения |
| --- | --- | --- | --- | --- |
| products.csv | 5 | 2–6 | stg_products | category, subcategory, manufacturer, product |
| sizes.csv | 2 | 2–3 | stg_sizes | size |
| stock.csv | 10 | 2–11 | stg_stock | stock_item |
| users.csv | 2 | 2–3 | stg_users | app_role, customer |
| orders.csv | 1 | 2 | stg_orders | sales_order, order_line |

## Поля

| Файл | Поле | Смысл |
| --- | --- | --- |
| products.csv | category | Категория товара («Ботинки») |
| | subcategory | Подкатегория («Основной ассортимент») |
| | image_path | Относительный путь к изображению (пусто) |
| | name | Название модели |
| | manufacturer | Производитель («Учебная фабрика») |
| | description | Описание |
| | composition | Состав («Текстиль и полимер») |
| | price | Текущая цена модели |
| sizes.csv | label | Маркировка размера (42, 43), хранится строкой |
| stock.csv | name, manufacturer | Определяют модель (пара должна быть в products.csv) |
| | size | Маркировка (должна быть в sizes.csv) |
| | available | Остаток размерной позиции |
| users.csv | last_name, first_name, patronymic | ФИО клиента |
| | login | Уникальный логин (client, buyer) |
| | role | Роль в исходной системе («Клиент») |
| orders.csv | order_id | Номер заказа в источнике |
| | ordered_at | Дата и время заказа (YYYY-MM-DD HH:MM:SS) |
| | full_name | ФИО; должно определять ровно одного клиента |
| | category, name, manufacturer, size | Определяют модель и размерную позицию |
| | quantity | Количество в строке |
| | unit_price | Цена покупки (историческая) |

## Контрольные значения context.json

subject — «Магазин лыжной экипировки»; rows: products 5, sizes 2, stock 10, users 2, orders 1; historical_order_total — 115. Сумма остатков (из stg_stock) — 19.

## Преобразования и исправления

Исправлений данных не потребовалось: пробелов по краям и неразрывных пробелов в CSV нет, все названия и маркировки связываются однозначно. Справочники category, subcategory, manufacturer и app_role получаются из уникальных значений; цена покупки берётся из `stg_orders.unit_price` и не заменяется текущей `product.price`. Несколько строк одного заказа дают один `sales_order` и отдельные `order_line`; в варианте одна строка и один заказ.
