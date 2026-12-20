
-- -- ==========================================
-- -- GOLD LAYER: LOAD ALL FACT TABLES
-- -- ==========================================


-- -- IMPROVE INVENTORY SNAPSHOT UNIQUENESS

-- ALTER TABLE gold.fact_inventory
-- DROP CONSTRAINT IF EXISTS fact_inventory_inventory_id_key;

-- CREATE UNIQUE INDEX IF NOT EXISTS uq_fact_inventory_snapshot
-- ON gold.fact_inventory(inventory_id, snapshot_date_key);


-- -- 1. LOAD ORDERS FACT

-- INSERT INTO gold.fact_orders (
--     order_id,
--     customer_key,
--     product_key,
--     order_date_key,
--     quantity,
--     unit_price,
--     total_amount,
--     order_status
-- )
-- SELECT
--     o.order_id,
--     c.customer_key,
--     p.product_key,
--     d.date_key,
--     o.quantity,
--     o.unit_price,
--     o.total_amount,
--     o.order_status
-- FROM silver.orders o

-- JOIN gold.dim_customer c
--     ON c.customer_id = o.customer_id
--    AND (
--        (
--            o.order_date >= c.effective_start_date
--            AND (
--                c.effective_end_date IS NULL
--                OR o.order_date <= c.effective_end_date
--            )
--        )
--        OR (o.order_date IS NULL AND c.is_current = TRUE)
--    )

-- JOIN gold.dim_product p
--     ON p.product_id = o.product_id

-- LEFT JOIN gold.dim_date d
--     ON d.full_date = o.order_date

-- ON CONFLICT (order_id) DO NOTHING;


-- -- 2. LOAD SHIPMENTS FACT

-- INSERT INTO gold.fact_shipments (
--     shipment_id,
--     order_id,
--     customer_key,
--     product_key,
--     warehouse_key,
--     dispatch_date_key,
--     expected_delivery_date_key,
--     delivery_date_key,
--     delivery_status,
--     delivery_attempts
-- )
-- SELECT
--     s.shipment_id,
--     s.order_id,
--     c.customer_key,
--     p.product_key,
--     w.warehouse_key,
--     dd.date_key,
--     ed.date_key,
--     vd.date_key,
--     s.delivery_status,
--     s.delivery_attempts
-- FROM silver.shipments s

-- JOIN silver.orders o
--     ON o.order_id = s.order_id

-- JOIN gold.dim_customer c
--     ON c.customer_id = o.customer_id
--    AND (
--        (
--            o.order_date >= c.effective_start_date
--            AND (
--                c.effective_end_date IS NULL
--                OR o.order_date <= c.effective_end_date
--            )
--        )
--        OR (o.order_date IS NULL AND c.is_current = TRUE)
--    )

-- JOIN gold.dim_product p
--     ON p.product_id = o.product_id

-- JOIN gold.dim_warehouse w
--     ON w.warehouse_id = s.warehouse_id

-- LEFT JOIN gold.dim_date dd
--     ON dd.full_date = s.dispatch_date

-- LEFT JOIN gold.dim_date ed
--     ON ed.full_date = s.expected_delivery_date

-- LEFT JOIN gold.dim_date vd
--     ON vd.full_date = s.delivery_date

-- ON CONFLICT (shipment_id) DO NOTHING;


-- -- 3. LOAD INVENTORY FACT

-- INSERT INTO gold.fact_inventory (
--     inventory_id,
--     product_key,
--     warehouse_key,
--     snapshot_date_key,
--     stock_quantity,
--     reserved_quantity,
--     available_stock,
--     reorder_level,
--     stock_status
-- )
-- SELECT
--     i.inventory_id,
--     p.product_key,
--     w.warehouse_key,
--     d.date_key,
--     i.stock_quantity,
--     i.reserved_quantity,
--     i.available_stock,
--     i.reorder_level,
--     i.stock_status
-- FROM silver.inventory i

-- JOIN gold.dim_product p
--     ON p.product_id = i.product_id

-- JOIN gold.dim_warehouse w
--     ON w.warehouse_id = i.warehouse_id

-- LEFT JOIN gold.dim_date d
--     ON d.full_date = i.last_updated

-- ON CONFLICT (inventory_id, snapshot_date_key) DO NOTHING;



-- ==========================================
-- GOLD LAYER: INCREMENTAL FACT TABLE LOADING
-- ==========================================


-- 1. INVENTORY SNAPSHOT UNIQUENESS

ALTER TABLE gold.fact_inventory
DROP CONSTRAINT IF EXISTS fact_inventory_inventory_id_key;

CREATE UNIQUE INDEX IF NOT EXISTS uq_fact_inventory_snapshot
ON gold.fact_inventory(inventory_id, snapshot_date_key);


-- 2. LOAD ORDERS FACT

INSERT INTO gold.fact_orders (
    order_id,
    customer_key,
    product_key,
    order_date_key,
    quantity,
    unit_price,
    total_amount,
    order_status
)
SELECT
    o.order_id,
    c.customer_key,
    p.product_key,
    d.date_key,
    o.quantity,
    o.unit_price,
    o.total_amount,
    o.order_status
FROM silver.orders o

JOIN gold.dim_customer c
    ON c.customer_id = o.customer_id
   AND o.order_date >= c.effective_start_date
   AND (
       c.effective_end_date IS NULL
       OR o.order_date <= c.effective_end_date
   )

JOIN gold.dim_product p
    ON p.product_id = o.product_id

LEFT JOIN gold.dim_date d
    ON d.full_date = o.order_date

ON CONFLICT (order_id) DO NOTHING;


-- 3. LOAD SHIPMENTS FACT

INSERT INTO gold.fact_shipments (
    shipment_id,
    order_id,
    customer_key,
    product_key,
    warehouse_key,
    dispatch_date_key,
    expected_delivery_date_key,
    delivery_date_key,
    delivery_status,
    delivery_attempts
)
SELECT
    s.shipment_id,
    s.order_id,
    c.customer_key,
    p.product_key,
    w.warehouse_key,
    dd.date_key,
    ed.date_key,
    vd.date_key,
    s.delivery_status,
    s.delivery_attempts
FROM silver.shipments s

JOIN silver.orders o
    ON o.order_id = s.order_id

JOIN gold.dim_customer c
    ON c.customer_id = o.customer_id
   AND o.order_date >= c.effective_start_date
   AND (
       c.effective_end_date IS NULL
       OR o.order_date <= c.effective_end_date
   )

JOIN gold.dim_product p
    ON p.product_id = o.product_id

JOIN gold.dim_warehouse w
    ON w.warehouse_id = s.warehouse_id

LEFT JOIN gold.dim_date dd
    ON dd.full_date = s.dispatch_date

LEFT JOIN gold.dim_date ed
    ON ed.full_date = s.expected_delivery_date

LEFT JOIN gold.dim_date vd
    ON vd.full_date = s.delivery_date

ON CONFLICT (shipment_id) DO NOTHING;


-- 4. LOAD INVENTORY FACT

INSERT INTO gold.fact_inventory (
    inventory_id,
    product_key,
    warehouse_key,
    snapshot_date_key,
    stock_quantity,
    reserved_quantity,
    available_stock,
    reorder_level,
    stock_status
)
SELECT
    i.inventory_id,
    p.product_key,
    w.warehouse_key,
    d.date_key,
    i.stock_quantity,
    i.reserved_quantity,
    i.available_stock,
    i.reorder_level,
    i.stock_status
FROM silver.inventory i

JOIN gold.dim_product p
    ON p.product_id = i.product_id

JOIN gold.dim_warehouse w
    ON w.warehouse_id = i.warehouse_id

LEFT JOIN gold.dim_date d
    ON d.full_date = i.last_updated

ON CONFLICT (inventory_id, snapshot_date_key) DO NOTHING;

