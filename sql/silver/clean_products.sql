
-- ==========================================
-- SILVER LAYER - PRODUCT TRANSFORMATION
-- ==========================================

INSERT INTO silver.products (
    product_id,
    product_name,
    category,
    unit_price,
    weight_kg,
    source_file,
    ingested_at,
    batch_id
)
SELECT DISTINCT ON (TRIM(product_id))
    TRIM(product_id),
    TRIM(product_name),
    TRIM(category),
    ROUND(unit_price::NUMERIC, 2),
    ROUND(weight_kg::NUMERIC, 2),
    source_file,
    ingested_at,
    batch_id
FROM bronze.products_raw
WHERE product_id IS NOT NULL
  AND TRIM(product_id) <> ''
  AND product_name IS NOT NULL
  AND TRIM(product_name) <> ''
  AND category IS NOT NULL
  AND TRIM(category) <> ''
  AND unit_price IS NOT NULL
  AND unit_price >= 0
  AND weight_kg IS NOT NULL
  AND weight_kg >= 0
ORDER BY TRIM(product_id), ingested_at DESC
ON CONFLICT (product_id) DO NOTHING;
