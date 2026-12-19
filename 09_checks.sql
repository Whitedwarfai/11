-- 09_checks.sql — проверочные опыты. Выполнять ТОЛЬКО в pm11_check_v15 после принятого импорта.
-- Каждый блок выполнять отдельным нажатием «Вперёд».

-- 1. Историческая цена: до, после изменения прайса и после ROLLBACK (один блок целиком)
START TRANSACTION;
SET @pid := (SELECT s.product_id FROM stock_item s JOIN order_line l USING(item_id) ORDER BY l.order_id,l.item_id LIMIT 1);
SELECT 'before' AS phase,price AS current_price,(SELECT SUM(quantity*unit_price) FROM order_line) AS history_total FROM product WHERE product_id=@pid;
UPDATE product SET price=price+17 WHERE product_id=@pid;
SELECT 'after' AS phase,price AS current_price,(SELECT SUM(quantity*unit_price) FROM order_line) AS history_total FROM product WHERE product_id=@pid;
ROLLBACK;
SELECT 'restored' AS phase,price AS current_price,(SELECT SUM(quantity*unit_price) FROM order_line) AS history_total FROM product WHERE product_id=@pid;

-- 2. Повторная пара модель + маркировка (ожидается #1062)
INSERT INTO stock_item(product_id,size_id,available)
SELECT product_id,size_id,available FROM stock_item ORDER BY item_id LIMIT 1;

-- 3. Отрицательный остаток (ожидается #4025)
UPDATE stock_item SET available=-1 ORDER BY item_id LIMIT 1;

-- 4. Ссылка на отсутствующую модель (ожидается #1452)
INSERT INTO stock_item(product_id,size_id,available)
SELECT MAX(product_id)+1000,(SELECT MIN(size_id) FROM size),0 FROM product;

-- 5. Допустимое изменение с возвратом состояния (один блок целиком)
START TRANSACTION;
SELECT item_id,available FROM stock_item ORDER BY item_id LIMIT 1;
UPDATE stock_item SET available=available+1 ORDER BY item_id LIMIT 1;
SELECT item_id,available FROM stock_item ORDER BY item_id LIMIT 1;
ROLLBACK;
