BEGIN;

CREATE TABLE IF NOT EXISTS lab5_generation (
    id INTEGER PRIMARY KEY,
    generated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

DO $$
DECLARE
    v_generated_orders INTEGER;
BEGIN
    IF EXISTS (
        SELECT 1
        FROM lab5_generation
        WHERE id = 1
    ) THEN
        RAISE NOTICE 'Lab 5 data already generated. Skipping.';
        RETURN;
    END IF;

    IF (SELECT COUNT(*) FROM products) <> 10 THEN
        RAISE EXCEPTION 'Expected exactly 10 products';
    END IF;

    IF (SELECT COUNT(*) FROM customers) < 1 THEN
        RAISE EXCEPTION 'No customers found';
    END IF;

    UPDATE products
    SET stock_quantity = 10100;

    CREATE TEMP TABLE lab5_new_orders (
        id INTEGER PRIMARY KEY
    ) ON COMMIT DROP;

    WITH customer_pool AS (
        SELECT
            id,
            ROW_NUMBER() OVER (ORDER BY id) AS rn
        FROM customers
    ),
    new_orders AS (
        INSERT INTO orders (customer_id, created_at, status)
        SELECT
            cp.id,
            now() - (random() * INTERVAL '365 days'),
            CASE
                WHEN g.n % 10 < 7 THEN 'shipped'
                WHEN g.n % 10 < 8 THEN 'paid'
                ELSE 'cancelled'
            END
        FROM generate_series(1, 12500) AS g(n)
        JOIN customer_pool cp
          ON cp.rn = ((g.n - 1) % (SELECT COUNT(*) FROM customers)) + 1
        RETURNING id
    )
    INSERT INTO lab5_new_orders (id)
    SELECT id
    FROM new_orders;

    GET DIAGNOSTICS v_generated_orders = ROW_COUNT;

    INSERT INTO order_items (
        order_id,
        product_id,
        quantity,
        unit_price
    )
    SELECT
        o.id,
        p.id,
        1,
        p.price
    FROM lab5_new_orders o
    CROSS JOIN products p
    JOIN orders ord ON ord.id = o.id
    WHERE ord.status IN ('shipped', 'paid')
    ORDER BY o.id, p.id;

    ANALYZE orders;
    ANALYZE order_items;
    ANALYZE products;

    INSERT INTO lab5_generation (id)
    VALUES (1);

    RAISE NOTICE 'Generated % orders.', v_generated_orders;
    RAISE NOTICE 'Generated 100000 order items.';
END;
$$;

COMMIT;
