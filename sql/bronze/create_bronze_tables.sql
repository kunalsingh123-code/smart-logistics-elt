
-- ==========================================
-- SMART LOGISTICS DATA PLATFORM
-- BRONZE LAYER - TABLE CREATION
-- ==========================================

CREATE SCHEMA IF NOT EXISTS bronze;


-- 1. CUSTOMERS RAW
CREATE TABLE IF NOT EXISTS bronze.customers_raw (
    customer_id TEXT,
    customer_name TEXT,
    email TEXT,
    phone BIGINT,
    address TEXT,
    city TEXT,
    state TEXT,
    pincode BIGINT,
    registration_date TEXT,
    source_file TEXT,
    ingested_at TIMESTAMPTZ,
    batch_id TEXT
);


-- 2. PRODUCTS RAW
CREATE TABLE IF NOT EXISTS bronze.products_raw (
    product_id TEXT,
    product_name TEXT,
    category TEXT,
    unit_price DOUBLE PRECISION,
    weight_kg DOUBLE PRECISION,
    source_file TEXT,
    ingested_at TIMESTAMPTZ,
    batch_id TEXT
);


-- 3. INVENTORY RAW
CREATE TABLE IF NOT EXISTS bronze.inventory_raw (
    inventory_id TEXT,
    warehouse_id TEXT,
    warehouse_name TEXT,
    warehouse_city TEXT,
    warehouse_state TEXT,
    product_id TEXT,
    stock_quantity BIGINT,
    reserved_quantity BIGINT,
    reorder_level DOUBLE PRECISION,
    last_updated TEXT,
    source_file TEXT,
    ingested_at TIMESTAMPTZ,
    batch_id TEXT
);


-- 4. ORDERS RAW
CREATE TABLE IF NOT EXISTS bronze.orders_raw (
    order_id TEXT,
    customer_id TEXT,
    product_id TEXT,
    quantity BIGINT,
    unit_price DOUBLE PRECISION,
    total_amount DOUBLE PRECISION,
    order_date TEXT,
    order_status TEXT,
    source_file TEXT,
    ingested_at TIMESTAMPTZ,
    batch_id TEXT
);


-- 5. SHIPMENTS RAW
CREATE TABLE IF NOT EXISTS bronze.shipments_raw (
    shipment_id TEXT,
    order_id TEXT,
    warehouse_id TEXT,
    warehouse_city TEXT,
    warehouse_state TEXT,
    transport_partner TEXT,
    tracking_number TEXT,
    dispatch_date TEXT,
    expected_delivery_date TEXT,
    delivery_date TEXT,
    delivery_status TEXT,
    delivery_attempts BIGINT,
    source_file TEXT,
    ingested_at TIMESTAMPTZ,
    batch_id TEXT
);
