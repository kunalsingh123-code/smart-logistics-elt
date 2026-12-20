
-- ==========================================
-- CAPTURE REJECTED RECORDS FROM BRONZE
-- ==========================================


-- 1. REJECTED CUSTOMERS
-- Missing mandatory fields and duplicate customer IDs

WITH ranked AS (
    SELECT
        c.*,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(customer_id)
            ORDER BY ingested_at DESC, customer_name
        ) AS row_num
    FROM bronze.customers_raw c
),

candidates AS (
    SELECT
        'bronze.customers_raw' AS source_table,
        COALESCE(NULLIF(TRIM(customer_id), ''), 'UNKNOWN') AS record_id,

        CASE
            WHEN customer_id IS NULL OR TRIM(customer_id) = ''
                THEN 'MISSING_CUSTOMER_ID'
            WHEN customer_name IS NULL OR TRIM(customer_name) = ''
                THEN 'MISSING_CUSTOMER_NAME'
            ELSE 'DUPLICATE_CUSTOMER_ID'
        END AS rejection_reason,

        TO_JSONB(r) - 'row_num' AS raw_record,
        batch_id
    FROM ranked r
    WHERE customer_id IS NULL
       OR TRIM(customer_id) = ''
       OR customer_name IS NULL
       OR TRIM(customer_name) = ''
       OR row_num > 1
)

INSERT INTO audit.rejected_records (
    source_table,
    record_id,
    rejection_reason,
    raw_record,
    batch_id
)
SELECT
    c.source_table,
    c.record_id,
    c.rejection_reason,
    c.raw_record,
    c.batch_id
FROM candidates c
WHERE NOT EXISTS (
    SELECT 1
    FROM audit.rejected_records r
    WHERE r.source_table = c.source_table
      AND r.batch_id IS NOT DISTINCT FROM c.batch_id
      AND r.rejection_reason = c.rejection_reason
      AND r.raw_record = c.raw_record
);


-- 2. REJECTED PRODUCTS

WITH candidates AS (
    SELECT
        'bronze.products_raw' AS source_table,
        COALESCE(NULLIF(TRIM(product_id), ''), 'UNKNOWN') AS record_id,

        CASE
            WHEN product_id IS NULL OR TRIM(product_id) = ''
                THEN 'MISSING_PRODUCT_ID'
            WHEN product_name IS NULL OR TRIM(product_name) = ''
                THEN 'MISSING_PRODUCT_NAME'
            WHEN category IS NULL OR TRIM(category) = ''
                THEN 'MISSING_CATEGORY'
            WHEN unit_price IS NULL OR unit_price < 0
                THEN 'INVALID_UNIT_PRICE'
            WHEN weight_kg IS NULL OR weight_kg < 0
                THEN 'INVALID_WEIGHT'
        END AS rejection_reason,

        TO_JSONB(p) AS raw_record,
        batch_id
    FROM bronze.products_raw p
    WHERE product_id IS NULL
       OR TRIM(product_id) = ''
       OR product_name IS NULL
       OR TRIM(product_name) = ''
       OR category IS NULL
       OR TRIM(category) = ''
       OR unit_price IS NULL
       OR unit_price < 0
       OR weight_kg IS NULL
       OR weight_kg < 0
)

INSERT INTO audit.rejected_records (
    source_table,
    record_id,
    rejection_reason,
    raw_record,
    batch_id
)
SELECT
    c.source_table,
    c.record_id,
    c.rejection_reason,
    c.raw_record,
    c.batch_id
FROM candidates c
WHERE NOT EXISTS (
    SELECT 1
    FROM audit.rejected_records r
    WHERE r.source_table = c.source_table
      AND r.batch_id IS NOT DISTINCT FROM c.batch_id
      AND r.rejection_reason = c.rejection_reason
      AND r.raw_record = c.raw_record
);


-- 3. REJECTED INVENTORY

WITH candidates AS (
    SELECT
        'bronze.inventory_raw' AS source_table,
        COALESCE(NULLIF(TRIM(inventory_id), ''), 'UNKNOWN') AS record_id,

        CASE
            WHEN inventory_id IS NULL OR TRIM(inventory_id) = ''
                THEN 'MISSING_INVENTORY_ID'
            WHEN warehouse_id IS NULL OR TRIM(warehouse_id) = ''
                THEN 'MISSING_WAREHOUSE_ID'
            WHEN product_id IS NULL OR TRIM(product_id) = ''
                THEN 'MISSING_PRODUCT_ID'
            WHEN stock_quantity IS NULL OR stock_quantity < 0
                THEN 'INVALID_STOCK_QUANTITY'
            WHEN reserved_quantity IS NULL OR reserved_quantity < 0
                THEN 'INVALID_RESERVED_QUANTITY'
            WHEN reserved_quantity > stock_quantity
                THEN 'RESERVED_STOCK_EXCEEDS_AVAILABLE_STOCK'
        END AS rejection_reason,

        TO_JSONB(i) AS raw_record,
        batch_id
    FROM bronze.inventory_raw i
    WHERE inventory_id IS NULL
       OR TRIM(inventory_id) = ''
       OR warehouse_id IS NULL
       OR TRIM(warehouse_id) = ''
       OR product_id IS NULL
       OR TRIM(product_id) = ''
       OR stock_quantity IS NULL
       OR stock_quantity < 0
       OR reserved_quantity IS NULL
       OR reserved_quantity < 0
       OR reserved_quantity > stock_quantity
)

INSERT INTO audit.rejected_records (
    source_table,
    record_id,
    rejection_reason,
    raw_record,
    batch_id
)
SELECT
    c.source_table,
    c.record_id,
    c.rejection_reason,
    c.raw_record,
    c.batch_id
FROM candidates c
WHERE NOT EXISTS (
    SELECT 1
    FROM audit.rejected_records r
    WHERE r.source_table = c.source_table
      AND r.batch_id IS NOT DISTINCT FROM c.batch_id
      AND r.rejection_reason = c.rejection_reason
      AND r.raw_record = c.raw_record
);


-- 4. REJECTED ORDERS

WITH candidates AS (
    SELECT
        'bronze.orders_raw' AS source_table,
        COALESCE(NULLIF(TRIM(o.order_id), ''), 'UNKNOWN') AS record_id,

        CASE
            WHEN o.order_id IS NULL OR TRIM(o.order_id) = ''
                THEN 'MISSING_ORDER_ID'
            WHEN c.customer_id IS NULL
                THEN 'INVALID_CUSTOMER_REFERENCE'
            WHEN p.product_id IS NULL
                THEN 'INVALID_PRODUCT_REFERENCE'
            WHEN o.quantity IS NULL OR o.quantity <= 0
                THEN 'INVALID_ORDER_QUANTITY'
            WHEN o.unit_price IS NULL OR o.unit_price < 0
                THEN 'INVALID_UNIT_PRICE'
            WHEN o.total_amount IS NULL OR o.total_amount < 0
                THEN 'INVALID_TOTAL_AMOUNT'
            WHEN o.order_status NOT IN (
                'Delivered', 'Shipped', 'Processing',
                'Confirmed', 'Pending', 'Cancelled'
            ) OR o.order_status IS NULL
                THEN 'INVALID_ORDER_STATUS'
            WHEN o.total_amount <>
                 ROUND(o.quantity * o.unit_price::NUMERIC, 2)
                THEN 'TOTAL_AMOUNT_MISMATCH'
        END AS rejection_reason,

        TO_JSONB(o) AS raw_record,
        o.batch_id

    FROM bronze.orders_raw o

    LEFT JOIN silver.customers c
        ON TRIM(o.customer_id) = c.customer_id

    LEFT JOIN silver.products p
        ON TRIM(o.product_id) = p.product_id

    WHERE o.order_id IS NULL
       OR TRIM(o.order_id) = ''
       OR c.customer_id IS NULL
       OR p.product_id IS NULL
       OR o.quantity IS NULL
       OR o.quantity <= 0
       OR o.unit_price IS NULL
       OR o.unit_price < 0
       OR o.total_amount IS NULL
       OR o.total_amount < 0
       OR o.order_status NOT IN (
           'Delivered', 'Shipped', 'Processing',
           'Confirmed', 'Pending', 'Cancelled'
       )
       OR o.order_status IS NULL
       OR o.total_amount <>
          ROUND(o.quantity * o.unit_price::NUMERIC, 2)
)

INSERT INTO audit.rejected_records (
    source_table,
    record_id,
    rejection_reason,
    raw_record,
    batch_id
)
SELECT
    c.source_table,
    c.record_id,
    c.rejection_reason,
    c.raw_record,
    c.batch_id
FROM candidates c
WHERE NOT EXISTS (
    SELECT 1
    FROM audit.rejected_records r
    WHERE r.source_table = c.source_table
      AND r.batch_id IS NOT DISTINCT FROM c.batch_id
      AND r.rejection_reason = c.rejection_reason
      AND r.raw_record = c.raw_record
);


-- 5. REJECTED SHIPMENTS

WITH candidates AS (
    SELECT
        'bronze.shipments_raw' AS source_table,
        COALESCE(NULLIF(TRIM(s.shipment_id), ''), 'UNKNOWN') AS record_id,

        CASE
            WHEN s.shipment_id IS NULL OR TRIM(s.shipment_id) = ''
                THEN 'MISSING_SHIPMENT_ID'
            WHEN s.order_id IS NULL OR TRIM(s.order_id) = ''
                THEN 'MISSING_ORDER_ID'
            WHEN o.order_id IS NULL
                THEN 'INVALID_ORDER_REFERENCE'
            WHEN s.warehouse_id IS NULL OR TRIM(s.warehouse_id) = ''
                THEN 'MISSING_WAREHOUSE_ID'
            WHEN s.delivery_attempts IS NULL OR s.delivery_attempts < 0
                THEN 'INVALID_DELIVERY_ATTEMPTS'
            WHEN s.delivery_status NOT IN (
                'Delivered', 'In Transit',
                'Out for Delivery', 'Failed'
            ) OR s.delivery_status IS NULL
                THEN 'INVALID_DELIVERY_STATUS'
            WHEN s.delivery_status = 'Delivered'
                 AND (
                     s.delivery_date IS NULL
                     OR TRIM(s.delivery_date) !~ '^\d{4}-\d{2}-\d{2}$'
                 )
                THEN 'MISSING_OR_INVALID_DELIVERY_DATE'
        END AS rejection_reason,

        TO_JSONB(s) AS raw_record,
        s.batch_id

    FROM bronze.shipments_raw s

    LEFT JOIN silver.orders o
        ON TRIM(s.order_id) = o.order_id

    WHERE s.shipment_id IS NULL
       OR TRIM(s.shipment_id) = ''
       OR s.order_id IS NULL
       OR TRIM(s.order_id) = ''
       OR o.order_id IS NULL
       OR s.warehouse_id IS NULL
       OR TRIM(s.warehouse_id) = ''
       OR s.delivery_attempts IS NULL
       OR s.delivery_attempts < 0
       OR s.delivery_status NOT IN (
           'Delivered', 'In Transit',
           'Out for Delivery', 'Failed'
       )
       OR s.delivery_status IS NULL
       OR (
           s.delivery_status = 'Delivered'
           AND (
               s.delivery_date IS NULL
               OR TRIM(s.delivery_date) !~ '^\d{4}-\d{2}-\d{2}$'
           )
       )
)

INSERT INTO audit.rejected_records (
    source_table,
    record_id,
    rejection_reason,
    raw_record,
    batch_id
)
SELECT
    c.source_table,
    c.record_id,
    c.rejection_reason,
    c.raw_record,
    c.batch_id
FROM candidates c
WHERE NOT EXISTS (
    SELECT 1
    FROM audit.rejected_records r
    WHERE r.source_table = c.source_table
      AND r.batch_id IS NOT DISTINCT FROM c.batch_id
      AND r.rejection_reason = c.rejection_reason
      AND r.raw_record = c.raw_record
);
