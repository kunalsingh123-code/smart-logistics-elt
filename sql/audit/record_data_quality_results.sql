
-- ==========================================
-- AUDIT: AUTOMATED DATA QUALITY RESULTS
-- ==========================================

WITH current_run AS (
    SELECT run_id
    FROM audit.pipeline_runs
    WHERE pipeline_name = 'incremental_silver_gold_load'
    ORDER BY run_id DESC
    LIMIT 1
),

quality_checks AS (

    -- 1. SILVER CUSTOMERS
    SELECT
        'SILVER' AS data_layer,
        'silver.customers' AS table_name,
        'mandatory_customer_fields' AS check_name,
        COUNT(*)::BIGINT AS records_checked,
        (COUNT(*) FILTER (
            WHERE customer_id IS NULL
               OR TRIM(customer_id) = ''
               OR customer_name IS NULL
               OR TRIM(customer_name) = ''
        ))::BIGINT AS failed_records,
        'Check customer ID and name' AS details
    FROM silver.customers

    UNION ALL

    -- 2. SILVER PRODUCTS
    SELECT
        'SILVER',
        'silver.products',
        'product_data_validation',
        COUNT(*)::BIGINT,
        (COUNT(*) FILTER (
            WHERE product_id IS NULL
               OR product_name IS NULL
               OR category IS NULL
               OR unit_price IS NULL
               OR unit_price < 0
               OR weight_kg IS NULL
               OR weight_kg < 0
        ))::BIGINT,
        'Check product fields, price and weight'
    FROM silver.products

    UNION ALL

    -- 3. SILVER INVENTORY
    SELECT
        'SILVER',
        'silver.inventory',
        'inventory_stock_validation',
        COUNT(*)::BIGINT,
        (COUNT(*) FILTER (
            WHERE stock_quantity < 0
               OR reserved_quantity < 0
               OR reserved_quantity > stock_quantity
               OR available_stock <> stock_quantity - reserved_quantity
        ))::BIGINT,
        'Check stock and available stock calculations'
    FROM silver.inventory

    UNION ALL

    -- 4. SILVER ORDERS
    SELECT
        'SILVER',
        'silver.orders',
        'order_data_validation',
        COUNT(*)::BIGINT,
        (COUNT(*) FILTER (
            WHERE quantity <= 0
               OR unit_price < 0
               OR total_amount < 0
               OR total_amount <> ROUND(quantity * unit_price, 2)
               OR NOT EXISTS (
                   SELECT 1
                   FROM silver.customers c
                   WHERE c.customer_id = orders.customer_id
               )
               OR NOT EXISTS (
                   SELECT 1
                   FROM silver.products p
                   WHERE p.product_id = orders.product_id
               )
        ))::BIGINT,
        'Check order quantities, amounts and references'
    FROM silver.orders orders

    UNION ALL

    -- 5. SILVER SHIPMENTS
    SELECT
        'SILVER',
        'silver.shipments',
        'shipment_data_validation',
        COUNT(*)::BIGINT,
        (COUNT(*) FILTER (
            WHERE delivery_attempts < 0
               OR delivery_status NOT IN (
                   'Delivered',
                   'In Transit',
                   'Out for Delivery',
                   'Failed'
               )
               OR (
                   delivery_status = 'Delivered'
                   AND delivery_date IS NULL
               )
               OR NOT EXISTS (
                   SELECT 1
                   FROM silver.orders o
                   WHERE o.order_id = shipments.order_id
               )
        ))::BIGINT,
        'Check delivery status, attempts and order references'
    FROM silver.shipments shipments

    UNION ALL

    -- 6. GOLD CUSTOMER DIMENSION
    SELECT
        'GOLD',
        'gold.dim_customer',
        'customer_count_reconciliation',
        1::BIGINT,
        CASE WHEN
            (SELECT COUNT(*) FROM silver.customers)
            =
            (SELECT COUNT(*) FROM gold.dim_customer
             WHERE is_current = TRUE)
        THEN 0 ELSE 1 END::BIGINT,
        'Compare current Silver and Gold customer counts'

    UNION ALL

    -- 7. GOLD PRODUCT DIMENSION
    SELECT
        'GOLD',
        'gold.dim_product',
        'product_count_reconciliation',
        1::BIGINT,
        CASE WHEN
            (SELECT COUNT(*) FROM silver.products)
            =
            (SELECT COUNT(*) FROM gold.dim_product)
        THEN 0 ELSE 1 END::BIGINT,
        'Compare Silver and Gold product counts'

    UNION ALL

    -- 8. GOLD WAREHOUSE DIMENSION
    SELECT
        'GOLD',
        'gold.dim_warehouse',
        'warehouse_count_reconciliation',
        1::BIGINT,
        CASE WHEN
            (SELECT COUNT(DISTINCT warehouse_id)
             FROM silver.inventory)
            =
            (SELECT COUNT(*) FROM gold.dim_warehouse)
        THEN 0 ELSE 1 END::BIGINT,
        'Compare Silver and Gold warehouse counts'

    UNION ALL

    -- 9. GOLD ORDERS FACT
    SELECT
        'GOLD',
        'gold.fact_orders',
        'order_count_reconciliation',
        1::BIGINT,
        CASE WHEN
            (SELECT COUNT(*) FROM silver.orders)
            =
            (SELECT COUNT(*) FROM gold.fact_orders)
        THEN 0 ELSE 1 END::BIGINT,
        'Compare Silver and Gold order counts'

    UNION ALL

    -- 10. GOLD SHIPMENTS FACT
    SELECT
        'GOLD',
        'gold.fact_shipments',
        'shipment_count_reconciliation',
        1::BIGINT,
        CASE WHEN
            (SELECT COUNT(*) FROM silver.shipments)
            =
            (SELECT COUNT(*) FROM gold.fact_shipments)
        THEN 0 ELSE 1 END::BIGINT,
        'Compare Silver and Gold shipment counts'

    UNION ALL

    -- 11. GOLD INVENTORY FACT
    SELECT
        'GOLD',
        'gold.fact_inventory',
        'inventory_count_reconciliation',
        1::BIGINT,
        CASE WHEN
            (SELECT COUNT(*) FROM silver.inventory)
            =
            (SELECT COUNT(*) FROM gold.fact_inventory)
        THEN 0 ELSE 1 END::BIGINT,
        'Compare Silver and Gold inventory counts'
)

INSERT INTO audit.data_quality_results (
    run_id,
    data_layer,
    table_name,
    check_name,
    records_checked,
    failed_records,
    check_status,
    details
)
SELECT
    r.run_id,
    q.data_layer,
    q.table_name,
    q.check_name,
    q.records_checked,
    q.failed_records,
    CASE
        WHEN q.failed_records = 0 THEN 'PASS'
        ELSE 'FAIL'
    END,
    q.details
FROM current_run r
CROSS JOIN quality_checks q

ON CONFLICT (run_id, table_name, check_name)
DO UPDATE SET
    records_checked = EXCLUDED.records_checked,
    failed_records = EXCLUDED.failed_records,
    check_status = EXCLUDED.check_status,
    details = EXCLUDED.details,
    checked_at = CURRENT_TIMESTAMP;
