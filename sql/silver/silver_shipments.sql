CREATE TABLE IF NOT EXISTS silver.shipments (
    shipment_id VARCHAR(30) PRIMARY KEY,
    order_id VARCHAR(30) NOT NULL,
    warehouse_id VARCHAR(30) NOT NULL,
    warehouse_city VARCHAR(100),
    warehouse_state VARCHAR(100),
    transport_partner VARCHAR(100),
    tracking_number VARCHAR(50),
    dispatch_date DATE,
    expected_delivery_date DATE,
    delivery_date DATE,
    delivery_status VARCHAR(30) NOT NULL,
    delivery_attempts BIGINT NOT NULL,

    source_file TEXT,
    ingested_at TIMESTAMPTZ,
    batch_id TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_delivery_attempts
        CHECK (delivery_attempts >= 0),

    CONSTRAINT chk_delivery_status
        CHECK (delivery_status IN (
            'Delivered',
            'In Transit',
            'Out for Delivery',
            'Failed'
        )),

    CONSTRAINT fk_shipment_order
        FOREIGN KEY (order_id)
        REFERENCES silver.orders(order_id)
);