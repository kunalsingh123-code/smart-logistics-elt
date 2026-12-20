
-- ==========================================
-- GOLD LAYER: CREATE FACT TABLES
-- ==========================================


-- 1. ORDERS FACT TABLE

CREATE TABLE IF NOT EXISTS gold.fact_orders (
    order_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id VARCHAR(30) NOT NULL UNIQUE,

    customer_key BIGINT NOT NULL
        REFERENCES gold.dim_customer(customer_key),

    product_key BIGINT NOT NULL
        REFERENCES gold.dim_product(product_key),

    order_date_key INTEGER
        REFERENCES gold.dim_date(date_key),

    quantity BIGINT NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0),
    total_amount NUMERIC(14,2) NOT NULL CHECK (total_amount >= 0),

    order_status VARCHAR(30) NOT NULL,
    order_count INTEGER NOT NULL DEFAULT 1 CHECK (order_count = 1),

    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);


-- 2. SHIPMENTS FACT TABLE

CREATE TABLE IF NOT EXISTS gold.fact_shipments (
    shipment_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    shipment_id VARCHAR(30) NOT NULL UNIQUE,
    order_id VARCHAR(30) NOT NULL,

    customer_key BIGINT NOT NULL
        REFERENCES gold.dim_customer(customer_key),

    product_key BIGINT NOT NULL
        REFERENCES gold.dim_product(product_key),

    warehouse_key BIGINT NOT NULL
        REFERENCES gold.dim_warehouse(warehouse_key),

    dispatch_date_key INTEGER
        REFERENCES gold.dim_date(date_key),

    expected_delivery_date_key INTEGER
        REFERENCES gold.dim_date(date_key),

    delivery_date_key INTEGER
        REFERENCES gold.dim_date(date_key),

    delivery_status VARCHAR(30) NOT NULL,
    delivery_attempts BIGINT NOT NULL CHECK (delivery_attempts >= 0),
    shipment_count INTEGER NOT NULL DEFAULT 1 CHECK (shipment_count = 1),

    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);


-- 3. INVENTORY FACT TABLE

CREATE TABLE IF NOT EXISTS gold.fact_inventory (
    inventory_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    inventory_id VARCHAR(30) NOT NULL UNIQUE,

    product_key BIGINT NOT NULL
        REFERENCES gold.dim_product(product_key),

    warehouse_key BIGINT NOT NULL
        REFERENCES gold.dim_warehouse(warehouse_key),

    snapshot_date_key INTEGER
        REFERENCES gold.dim_date(date_key),

    stock_quantity BIGINT NOT NULL,
    reserved_quantity BIGINT NOT NULL,
    available_stock BIGINT NOT NULL,
    reorder_level NUMERIC(10,2),
    stock_status VARCHAR(30),

    inventory_record_count INTEGER NOT NULL DEFAULT 1
        CHECK (inventory_record_count = 1),

    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,

    CHECK (available_stock = stock_quantity - reserved_quantity)
);
