CREATE TABLE IF NOT EXISTS silver.inventory (
    inventory_id VARCHAR(30) PRIMARY KEY,
    warehouse_id VARCHAR(30) NOT NULL,
    warehouse_name VARCHAR(150),
    warehouse_city VARCHAR(100),
    warehouse_state VARCHAR(100),
    product_id VARCHAR(30) NOT NULL,
    stock_quantity BIGINT NOT NULL,
    reserved_quantity BIGINT NOT NULL,
    available_stock BIGINT NOT NULL,
    reorder_level NUMERIC(10,2),
    stock_status VARCHAR(30),
    last_updated DATE,
    source_file TEXT,
    ingested_at TIMESTAMPTZ,
    batch_id TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_inventory_stock
        CHECK (stock_quantity >= 0),

    CONSTRAINT chk_inventory_reserved
        CHECK (reserved_quantity >= 0
               AND reserved_quantity <= stock_quantity),

    CONSTRAINT chk_inventory_available
        CHECK (available_stock = stock_quantity - reserved_quantity)
);