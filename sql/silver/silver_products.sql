CREATE TABLE IF NOT EXISTS silver.products (
    product_id VARCHAR(30) PRIMARY KEY,
    product_name VARCHAR(150) NOT NULL,
    category VARCHAR(100) NOT NULL,
    unit_price NUMERIC(12,2),
    weight_kg NUMERIC(10,2),
    source_file TEXT,
    ingested_at TIMESTAMPTZ,
    batch_id TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_product_price
        CHECK (unit_price >= 0),

    CONSTRAINT chk_product_weight
        CHECK (weight_kg >= 0)
);