CREATE TABLE IF NOT EXISTS silver.customers (
    customer_id VARCHAR(30) PRIMARY KEY,
    customer_name VARCHAR(150) NOT NULL,
    email VARCHAR(150),
    phone BIGINT,
    address TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    pincode BIGINT,
    registration_date DATE,
    source_file TEXT,
    ingested_at TIMESTAMPTZ,
    batch_id TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);