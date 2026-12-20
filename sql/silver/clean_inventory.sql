INSERT INTO silver.inventory (
    inventory_id,
    warehouse_id,
    warehouse_name,
    warehouse_city,
    warehouse_state,
    product_id,
    stock_quantity,
    reserved_quantity,
    available_stock,
    reorder_level,
    stock_status,
    last_updated,
    source_file,
    ingested_at,
    batch_id
)
SELECT
    TRIM(inventory_id),
    TRIM(warehouse_id),
    TRIM(warehouse_name),
    TRIM(warehouse_city),
    TRIM(warehouse_state),
    TRIM(product_id),
    stock_quantity,
    reserved_quantity,
    stock_quantity - reserved_quantity,
    ROUND(reorder_level::NUMERIC, 2),

    CASE
        WHEN stock_quantity - reserved_quantity = 0
            THEN 'OUT_OF_STOCK'
        WHEN reorder_level IS NULL
            THEN 'REORDER_LEVEL_MISSING'
        WHEN stock_quantity - reserved_quantity <= reorder_level
            THEN 'LOW_STOCK'
        ELSE 'IN_STOCK'
    END,

    CASE
        WHEN TRIM(last_updated) ~ '^\d{4}-\d{2}-\d{2}$'
        THEN TRIM(last_updated)::DATE
        ELSE NULL
    END,

    source_file,
    ingested_at,
    batch_id

FROM bronze.inventory_raw

WHERE inventory_id IS NOT NULL
  AND TRIM(inventory_id) <> ''
  AND warehouse_id IS NOT NULL
  AND TRIM(warehouse_id) <> ''
  AND product_id IS NOT NULL
  AND TRIM(product_id) <> ''
  AND stock_quantity >= 0
  AND reserved_quantity >= 0
  AND reserved_quantity <= stock_quantity

ON CONFLICT (inventory_id) DO NOTHING;