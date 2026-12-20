INSERT INTO silver.customers (
    customer_id,
    customer_name,
    email,
    phone,
    address,
    city,
    state,
    pincode,
    registration_date,
    source_file,
    ingested_at,
    batch_id
)
SELECT DISTINCT ON (TRIM(customer_id))
    TRIM(customer_id),
    TRIM(customer_name),
    NULLIF(LOWER(TRIM(email)), ''),
    phone,
    address,
    city,
    state,
    pincode,
    CASE
        WHEN TRIM(registration_date) ~ '^\d{4}-\d{2}-\d{2}$'
        THEN TRIM(registration_date)::DATE
        ELSE NULL
    END,
    source_file,
    ingested_at,
    batch_id
FROM bronze.customers_raw
WHERE customer_id IS NOT NULL
  AND TRIM(customer_id) <> ''
  AND customer_name IS NOT NULL
  AND TRIM(customer_name) <> ''
ORDER BY TRIM(customer_id), ingested_at DESC
ON CONFLICT (customer_id) DO NOTHING;