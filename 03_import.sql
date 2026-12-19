-- 03_import.sql — защищённый перенос из stg_таблиц в предметные таблицы (БД pm11_v15).
-- Выполнять файлом целиком (Импорт → SQL, пропуск 0, частичный импорт выключен).
DROP PROCEDURE IF EXISTS import_checked;
DELIMITER $$
CREATE PROCEDURE import_checked()
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  -- Защита от повторного приёма в заполненную БД
  IF (SELECT COUNT(*) FROM product)>0 OR (SELECT COUNT(*) FROM customer)>0 OR (SELECT COUNT(*) FROM sales_order)>0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Import rejected: target tables are not empty';
  END IF;

  -- Журнал пересчитывается при каждом вызове
  DELETE FROM import_issue;

  -- ===== products.csv =====
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT source_file,source_row,'product_required','Категория, подкатегория, название и производитель обязательны'
  FROM stg_products
  WHERE NULLIF(TRIM(category),'') IS NULL OR NULLIF(TRIM(subcategory),'') IS NULL
     OR NULLIF(TRIM(name),'') IS NULL OR NULLIF(TRIM(manufacturer),'') IS NULL;
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT source_file,source_row,'price_value','Цена должна быть положительным числом с точкой и не более чем двумя знаками'
  FROM stg_products
  WHERE TRIM(price) NOT REGEXP '^[0-9]+([.][0-9]{1,2})?$' OR TRIM(price) REGEXP '^0+([.]0+)?$';
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT a.source_file,a.source_row,'product_duplicate','Повторная пара название + производитель'
  FROM stg_products a JOIN stg_products b
    ON b.name=a.name AND b.manufacturer=a.manufacturer AND b.source_row<a.source_row;

  -- ===== sizes.csv =====
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT source_file,source_row,'size_required','Маркировка размера не должна быть пустой'
  FROM stg_sizes WHERE NULLIF(TRIM(label),'') IS NULL;
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT a.source_file,a.source_row,'size_duplicate','Повторная маркировка размера'
  FROM stg_sizes a JOIN stg_sizes b ON b.label=a.label AND b.source_row<a.source_row;

  -- ===== stock.csv =====
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT s.source_file,s.source_row,'stock_link','Модель или маркировка не найдена однозначно'
  FROM stg_stock s
  WHERE NOT EXISTS (SELECT 1 FROM stg_products p WHERE p.name=s.name AND p.manufacturer=s.manufacturer)
     OR NOT EXISTS (SELECT 1 FROM stg_sizes z WHERE z.label=s.size);
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT source_file,source_row,'available_value','Остаток должен быть целым неотрицательным числом'
  FROM stg_stock WHERE TRIM(available) NOT REGEXP '^[0-9]+$';
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT a.source_file,a.source_row,'stock_duplicate','Повторная позиция модель + размер'
  FROM stg_stock a JOIN stg_stock b
    ON b.name=a.name AND b.manufacturer=a.manufacturer AND b.size=a.size AND b.source_row<a.source_row;

  -- ===== users.csv =====
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT source_file,source_row,'user_required','Фамилия, имя, логин и роль обязательны'
  FROM stg_users
  WHERE NULLIF(TRIM(last_name),'') IS NULL OR NULLIF(TRIM(first_name),'') IS NULL
     OR NULLIF(TRIM(login),'') IS NULL OR NULLIF(TRIM(role),'') IS NULL;
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT a.source_file,a.source_row,'login_duplicate','Повторный логин'
  FROM stg_users a JOIN stg_users b ON b.login=a.login AND b.source_row<a.source_row;

  -- ===== orders.csv =====
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT source_file,source_row,'quantity_price','Количество и историческая цена должны быть положительными'
  FROM stg_orders
  WHERE TRIM(quantity) NOT REGEXP '^[0-9]+$' OR TRIM(quantity) REGEXP '^0+$'
     OR TRIM(unit_price) NOT REGEXP '^[0-9]+([.][0-9]{1,2})?$' OR TRIM(unit_price) REGEXP '^0+([.]0+)?$';
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT source_file,source_row,'order_item','Модель, категория или размерная позиция заказа не найдена в остатках'
  FROM stg_orders o
  WHERE NOT EXISTS (SELECT 1 FROM stg_stock s WHERE s.name=o.name AND s.manufacturer=o.manufacturer AND s.size=o.size)
     OR NOT EXISTS (SELECT 1 FROM stg_products p WHERE p.name=o.name AND p.manufacturer=o.manufacturer AND p.category=o.category);
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT source_file,source_row,'order_customer','ФИО должно определять ровно одного клиента'
  FROM stg_orders o
  WHERE (SELECT COUNT(*) FROM stg_users u
         WHERE CONCAT_WS(' ',u.last_name,u.first_name,NULLIF(u.patronymic,''))=o.full_name)<>1;
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT source_file,source_row,'order_date','Дата должна быть в формате YYYY-MM-DD HH:MM:SS'
  FROM stg_orders
  WHERE TRIM(ordered_at) NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$';
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT source_file,source_row,'order_id_value','Номер заказа должен быть целым положительным числом'
  FROM stg_orders WHERE TRIM(order_id) NOT REGEXP '^[0-9]+$' OR TRIM(order_id) REGEXP '^0+$';
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT a.source_file,a.source_row,'order_header','Строки одного заказа содержат разных клиентов или даты'
  FROM stg_orders a JOIN stg_orders b
    ON b.order_id=a.order_id AND (b.full_name<>a.full_name OR b.ordered_at<>a.ordered_at);
  INSERT IGNORE INTO import_issue(source_file,source_row,issue_code,reason)
  SELECT a.source_file,a.source_row,'order_price_conflict','Одна позиция заказа имеет разные цены покупки'
  FROM stg_orders a JOIN stg_orders b
    ON b.order_id=a.order_id AND b.name=a.name AND b.manufacturer=a.manufacturer AND b.size=a.size
   AND b.unit_price<>a.unit_price;

  COMMIT;
  IF (SELECT COUNT(*) FROM import_issue WHERE disposition='отклонено')>0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Import rejected: read import_issue, correct staging, call import_checked again';
  END IF;

  -- ===== Перенос одной транзакцией =====
  START TRANSACTION;
  INSERT INTO category(name) SELECT DISTINCT TRIM(category) FROM stg_products ORDER BY 1;
  INSERT INTO subcategory(category_id,name)
    SELECT DISTINCT c.category_id,TRIM(p.subcategory)
    FROM stg_products p JOIN category c ON c.name=TRIM(p.category);
  INSERT INTO manufacturer(name) SELECT DISTINCT TRIM(manufacturer) FROM stg_products ORDER BY 1;
  INSERT INTO size(label) SELECT TRIM(label) FROM stg_sizes ORDER BY source_row;
  INSERT INTO app_role(name) SELECT DISTINCT TRIM(role) FROM stg_users ORDER BY 1;
  INSERT INTO product(subcategory_id,manufacturer_id,name,image_path,description,composition,price)
    SELECT sc.subcategory_id,m.manufacturer_id,TRIM(p.name),IFNULL(p.image_path,''),
           IFNULL(p.description,''),IFNULL(p.composition,''),CAST(TRIM(p.price) AS DECIMAL(12,2))
    FROM stg_products p
    JOIN category c ON c.name=TRIM(p.category)
    JOIN subcategory sc ON sc.category_id=c.category_id AND sc.name=TRIM(p.subcategory)
    JOIN manufacturer m ON m.name=TRIM(p.manufacturer)
    ORDER BY p.source_row;
  INSERT INTO stock_item(product_id,size_id,available)
    SELECT pr.product_id,z.size_id,CAST(TRIM(s.available) AS UNSIGNED)
    FROM stg_stock s
    JOIN manufacturer m ON m.name=TRIM(s.manufacturer)
    JOIN product pr ON pr.name=TRIM(s.name) AND pr.manufacturer_id=m.manufacturer_id
    JOIN size z ON z.label=TRIM(s.size)
    ORDER BY s.source_row;
  INSERT INTO customer(login,last_name,first_name,patronymic,role_id)
    SELECT TRIM(u.login),TRIM(u.last_name),TRIM(u.first_name),IFNULL(TRIM(u.patronymic),''),r.role_id
    FROM stg_users u JOIN app_role r ON r.name=TRIM(u.role)
    ORDER BY u.source_row;
  INSERT INTO sales_order(order_id,customer_id,ordered_at)
    SELECT CAST(TRIM(o.order_id) AS UNSIGNED),c.customer_id,MIN(CAST(TRIM(o.ordered_at) AS DATETIME))
    FROM stg_orders o
    JOIN customer c ON CONCAT_WS(' ',c.last_name,c.first_name,NULLIF(c.patronymic,''))=o.full_name
    GROUP BY CAST(TRIM(o.order_id) AS UNSIGNED),c.customer_id;
  INSERT INTO order_line(order_id,item_id,quantity,unit_price)
    SELECT CAST(TRIM(o.order_id) AS UNSIGNED),si.item_id,
           SUM(CAST(TRIM(o.quantity) AS UNSIGNED)),MAX(CAST(TRIM(o.unit_price) AS DECIMAL(12,2)))
    FROM stg_orders o
    JOIN manufacturer m ON m.name=TRIM(o.manufacturer)
    JOIN product pr ON pr.name=TRIM(o.name) AND pr.manufacturer_id=m.manufacturer_id
    JOIN size z ON z.label=TRIM(o.size)
    JOIN stock_item si ON si.product_id=pr.product_id AND si.size_id=z.size_id
    GROUP BY CAST(TRIM(o.order_id) AS UNSIGNED),si.item_id;

  -- Контроль полноты до фиксации
  IF (SELECT COUNT(*) FROM product)<>(SELECT COUNT(*) FROM stg_products)
     OR (SELECT COUNT(*) FROM size)<>(SELECT COUNT(*) FROM stg_sizes)
     OR (SELECT COUNT(*) FROM stock_item)<>(SELECT COUNT(*) FROM stg_stock)
     OR (SELECT COUNT(*) FROM customer)<>(SELECT COUNT(*) FROM stg_users)
     OR (SELECT COUNT(*) FROM sales_order)<>(SELECT COUNT(DISTINCT order_id) FROM stg_orders)
     OR (SELECT SUM(available) FROM stock_item)<>(SELECT SUM(CAST(available AS SIGNED)) FROM stg_stock)
     OR (SELECT SUM(quantity*unit_price) FROM order_line)<>(SELECT SUM(CAST(quantity AS SIGNED)*CAST(unit_price AS DECIMAL(12,2))) FROM stg_orders) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Import rejected: control totals differ, transfer rolled back';
  END IF;
  COMMIT;
END$$
DELIMITER ;
CALL import_checked();
