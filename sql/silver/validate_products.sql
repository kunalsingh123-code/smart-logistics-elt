-- ==========================================
-- SILVER PRODUCTS - DATA QUALITY CHECKS
-- ==========================================

-- 1. Check duplicate product IDs
SELECT product_id, COUNT(*)
FROM silver.products
GROUP BY product_id
HAVING COUNT(*) > 1;


-- 2. Check missing mandatory fields
SELECT COUNT(*) AS missing_required_fields
FROM silver.products
WHERE product_id IS NULL
   OR product_name IS NULL
   OR category IS NULL;


-- 3. Check invalid prices
SELECT *
FROM silver.products
WHERE unit_price IS NULL
   OR unit_price < 0;


-- 4. Check invalid weights
SELECT *
FROM silver.products
WHERE weight_kg IS NULL
   OR weight_kg < 0;


-- 5. Product category summary
SELECT category, COUNT(*) AS total_products
FROM silver.products
GROUP BY category
ORDER BY category;


-- 6. Verify total products
SELECT COUNT(*) AS total_silver_products
FROM silver.products;