-- 04_queries.sql — представления и контрольные выборки после принятого импорта.
CREATE OR REPLACE VIEW catalog AS
SELECT p.product_id,p.name,m.name AS manufacturer,z.label AS size,s.available,p.price
FROM stock_item s
JOIN product p ON p.product_id=s.product_id
JOIN manufacturer m ON m.manufacturer_id=p.manufacturer_id
JOIN size z ON z.size_id=s.size_id;

CREATE OR REPLACE VIEW order_totals AS
SELECT o.order_id,o.ordered_at,
       CONCAT_WS(' ',c.last_name,c.first_name,NULLIF(c.patronymic,'')) AS customer,
       SUM(l.quantity*l.unit_price) AS total
FROM sales_order o
JOIN customer c ON c.customer_id=o.customer_id
JOIN order_line l ON l.order_id=o.order_id
GROUP BY o.order_id,o.ordered_at,c.customer_id;

SELECT name,manufacturer,size,available,price FROM catalog ORDER BY name,size LIMIT 5;
SELECT * FROM order_totals;
SELECT (SELECT COUNT(*) FROM product) AS models,
 (SELECT COUNT(*) FROM size) AS sizes,
 (SELECT COUNT(*) FROM stock_item) AS positions,
 (SELECT COUNT(*) FROM customer) AS customers,
 (SELECT COUNT(*) FROM sales_order) AS orders,
 (SELECT COUNT(*) FROM order_line) AS order_lines,
 (SELECT SUM(available) FROM stock_item) AS stock_total,
 (SELECT SUM(quantity*unit_price) FROM order_line) AS history_total;
