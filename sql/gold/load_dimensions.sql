

INSERT INTO gold.dim_customer (
    customer_id,
    customer_name,
    email,
    phone,
    city,
    state,
    effective_start_date,
    is_current
)
SELECT
    customer_id,
    customer_name,
    email,
    phone,
    city,
    state,
    DATE '1900-01-01',
    TRUE
FROM silver.customers
ON CONFLICT (customer_id) WHERE is_current = TRUE
DO NOTHING;


-- 2. LOAD PRODUCT DIMENSION

INSERT INTO gold.dim_product (
    product_id,
    product_name,
    category,
    unit_price,
    weight_kg
)
SELECT
    product_id,
    product_name,
    category,
    unit_price,
    weight_kg
FROM silver.products
ON CONFLICT (product_id) DO NOTHING;


-- 3. LOAD WAREHOUSE DIMENSION

INSERT INTO gold.dim_warehouse (
    warehouse_id,
    warehouse_name,
    warehouse_city,
    warehouse_state
)
SELECT DISTINCT ON (warehouse_id)
    warehouse_id,
    warehouse_name,
    warehouse_city,
    warehouse_state
FROM silver.inventory
WHERE warehouse_id IS NOT NULL
ORDER BY warehouse_id
ON CONFLICT (warehouse_id) DO NOTHING;


-- 4. LOAD DATE DIMENSION

WITH all_dates AS (
    SELECT order_date AS dt
    FROM silver.orders

    UNION ALL

    SELECT dispatch_date
    FROM silver.shipments

    UNION ALL

    SELECT expected_delivery_date
    FROM silver.shipments

    UNION ALL

    SELECT delivery_date
    FROM silver.shipments

    UNION ALL

    SELECT last_updated
    FROM silver.inventory

    UNION ALL

    SELECT registration_date
    FROM silver.customers
),

date_range AS (
    SELECT
        MIN(dt) AS min_date,
        MAX(dt) AS max_date
    FROM all_dates
    WHERE dt IS NOT NULL
),

calendar AS (
    SELECT generate_series(
        min_date::TIMESTAMP,
        max_date::TIMESTAMP,
        INTERVAL '1 day'
    )::DATE AS full_date
    FROM date_range
    WHERE min_date IS NOT NULL
)

INSERT INTO gold.dim_date (
    date_key,
    full_date,
    day_number,
    month_number,
    month_name,
    quarter_number,
    year_number,
    day_name,
    is_weekend
)
SELECT
    TO_CHAR(full_date, 'YYYYMMDD')::INTEGER,
    full_date,
    EXTRACT(DAY FROM full_date)::INTEGER,
    EXTRACT(MONTH FROM full_date)::INTEGER,
    TO_CHAR(full_date, 'FMMonth'),
    EXTRACT(QUARTER FROM full_date)::INTEGER,
    EXTRACT(YEAR FROM full_date)::INTEGER,
    TO_CHAR(full_date, 'FMDay'),
    EXTRACT(ISODOW FROM full_date) IN (6, 7)
FROM calendar
ON CONFLICT (date_key) DO NOTHING;
