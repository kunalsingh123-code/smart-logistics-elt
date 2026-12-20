
-- ==========================================
-- GOLD LAYER: CUSTOMER SCD TYPE 2
-- ==========================================


-- STEP 1: EXPIRE OLD CUSTOMER RECORDS
-- When customer details change, close the old version.

UPDATE gold.dim_customer d
SET
    effective_end_date = CURRENT_DATE - 1,
    is_current = FALSE
FROM silver.customers s
WHERE d.customer_id = s.customer_id
  AND d.is_current = TRUE
  AND (
      d.customer_name IS DISTINCT FROM s.customer_name
      OR d.email IS DISTINCT FROM s.email
      OR d.phone IS DISTINCT FROM s.phone
      OR d.city IS DISTINCT FROM s.city
      OR d.state IS DISTINCT FROM s.state
  );


-- STEP 2: INSERT NEW CUSTOMER VERSIONS
-- Insert new customers or changed customer records.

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
    s.customer_id,
    s.customer_name,
    s.email,
    s.phone,
    s.city,
    s.state,
    CURRENT_DATE,
    TRUE
FROM silver.customers s
WHERE NOT EXISTS (
    SELECT 1
    FROM gold.dim_customer d
    WHERE d.customer_id = s.customer_id
      AND d.is_current = TRUE
);
