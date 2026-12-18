CREATE INDEX IF NOT EXISTS idx_orders_customer_id
ON orders (customer_id);

CREATE INDEX IF NOT EXISTS idx_orders_status_created_at
ON orders (status, created_at);

CREATE INDEX IF NOT EXISTS idx_order_items_product_id
ON order_items (product_id);

ANALYZE orders;
ANALYZE order_items;

-- Частичный индекс для поиска новых заказов
CREATE INDEX IF NOT EXISTS idx_orders_new_created_at
ON orders (created_at)
WHERE status = 'new';

-- ⭐ Покрывающий индекс для заказов покупателя
CREATE INDEX IF NOT EXISTS idx_orders_customer_cover
ON orders (customer_id)
INCLUDE (id, created_at, status);

-- ⭐⭐ Полнотекстовый индекс для поиска товаров
CREATE INDEX IF NOT EXISTS idx_products_name_fts
ON products
USING GIN (to_tsvector('english', name));