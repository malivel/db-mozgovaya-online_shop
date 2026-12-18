-- 1. Поиск заказов конкретного покупателя

-- 1.1. Запрос до индекса
-- expect: plan seq
BEGIN;

DROP INDEX idx_orders_customer_id;
DROP INDEX idx_orders_customer_cover;

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM orders
WHERE customer_id = 500;

ROLLBACK;


-- 1.2. Запрос после индекса
-- expect: plan index
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM orders
WHERE customer_id = 500;


-- 2. Поиск отправленных заказов за последние 7 дней

-- 2.1. Запрос до индекса
-- expect: plan seq
BEGIN;

DROP INDEX idx_orders_status_created_at;

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM orders
WHERE status = 'shipped'
  AND created_at >= now() - INTERVAL '7 days';

ROLLBACK;


-- 2.2. Запрос после индекса
-- expect: plan index
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM orders
WHERE status = 'shipped'
  AND created_at >= now() - INTERVAL '7 days';


-- 3. Поиск позиций заказа по товару

-- 3.1. Запрос до индекса
-- expect: plan seq
BEGIN;

DROP INDEX idx_order_items_product_id;

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM order_items
WHERE product_id = 5;

ROLLBACK;


-- 3.2. Запрос после индекса
-- expect: plan index
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM order_items
WHERE product_id = 5;


-- 4. Индекс существует, но PostgreSQL его не использует
-- Запрос возвращает большую часть строк таблицы.

-- expect: plan seq
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM orders
WHERE status = 'shipped'
  AND created_at >= TIMESTAMPTZ '2026-01-01 00:00:00+00';


-- 5. Частичный индекс для новых заказов

-- expect: plan idx_orders_new_created_at
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM orders
WHERE status = 'new'
  AND created_at >= now() - INTERVAL '30 days';


-- 6. Покрывающий индекс и Index Only Scan

-- expect: plan only
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, created_at, status
FROM orders
WHERE customer_id = 500;


-- 7. Полнотекстовый поиск товаров через GIN
-- expect: plan index
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM products
WHERE to_tsvector('english', name)
      @@ plainto_tsquery('english', 'laptop');

      -- 8. Сравнение полнотекстового поиска с LIKE
-- expect: plan seq
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM products
WHERE name ILIKE '%laptop%';