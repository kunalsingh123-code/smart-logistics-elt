-- ==========================================
-- INITIALIZE BRONZE LOAD WATERMARKS
-- ==========================================

INSERT INTO audit.table_watermarks (
    table_name,
    last_successful_ingested_at,
    last_batch_id
)

SELECT
    'bronze.customers_raw',
    MAX(ingested_at),
    (ARRAY_AGG(batch_id ORDER BY ingested_at DESC))[1]
FROM bronze.customers_raw

UNION ALL

SELECT
    'bronze.products_raw',
    MAX(ingested_at),
    (ARRAY_AGG(batch_id ORDER BY ingested_at DESC))[1]
FROM bronze.products_raw

UNION ALL

SELECT
    'bronze.inventory_raw',
    MAX(ingested_at),
    (ARRAY_AGG(batch_id ORDER BY ingested_at DESC))[1]
FROM bronze.inventory_raw

UNION ALL

SELECT
    'bronze.orders_raw',
    MAX(ingested_at),
    (ARRAY_AGG(batch_id ORDER BY ingested_at DESC))[1]
FROM bronze.orders_raw

UNION ALL

SELECT
    'bronze.shipments_raw',
    MAX(ingested_at),
    (ARRAY_AGG(batch_id ORDER BY ingested_at DESC))[1]
FROM bronze.shipments_raw

ON CONFLICT (table_name) DO NOTHING;