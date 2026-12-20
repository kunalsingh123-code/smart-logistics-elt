CREATE TABLE IF NOT EXISTS silver.orders (
    order_id VARCHAR(30) PRIMARY KEY,
    customer_id VARCHAR(30) NOT NULL,
    product_id VARCHAR(30) NOT NULL,
    quantity BIGINT NOT NULL,
    unit_price NUMERIC(12,2) NOT NULL,
    total_amount NUMERIC(14,2) NOT NULL,
    order_date DATE,
    order_status VARCHAR(30) NOT NULL,

    source_file TEXT,
    ingested_at TIMESTAMPTZ,
    batch_id TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_order_quantity
        CHECK (quantity > 0),

    CONSTRAINT chk_order_unit_price
        CHECK (unit_price >= 0),

    CONSTRAINT chk_order_total
        CHECK (total_amount >= 0),

    CONSTRAINT chk_order_status
        CHECK (order_status IN (
            'Delivered',
            'Shipped',
            'Processing',
            'Confirmed',
            'Pending',
            'Cancelled'
        )),

    CONSTRAINT fk_order_customer
        FOREIGN KEY (customer_id)
        REFERENCES silver.customers(customer_id),

    CONSTRAINT fk_order_product
        FOREIGN KEY (product_id)
        REFERENCES silver.products(product_id)
);