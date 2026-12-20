-- Add source row count tracking

ALTER TABLE audit.table_watermarks
ADD COLUMN IF NOT EXISTS last_source_row_count BIGINT DEFAULT 0;


-- Initialize counts from existing Bronze tables

UPDATE audit.table_watermarks
SET last_source_row_count = (
    SELECT COUNT(*) FROM bronze.customers_raw
)
WHERE table_name = 'bronze.customers_raw';


UPDATE audit.table_watermarks
SET last_source_row_count = (
    SELECT COUNT(*) FROM bronze.products_raw
)
WHERE table_name = 'bronze.products_raw';


UPDATE audit.table_watermarks
SET last_source_row_count = (
    SELECT COUNT(*) FROM bronze.inventory_raw
)
WHERE table_name = 'bronze.inventory_raw';


UPDATE audit.table_watermarks
SET last_source_row_count = (
    SELECT COUNT(*) FROM bronze.orders_raw
)
WHERE table_name = 'bronze.orders_raw';


UPDATE audit.table_watermarks
SET last_source_row_count = (
    SELECT COUNT(*) FROM bronze.shipments_raw
)
WHERE table_name = 'bronze.shipments_raw';