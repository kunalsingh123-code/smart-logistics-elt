-- 1. Total inventory records
SELECT COUNT(*) AS total_records
FROM silver.inventory;


-- 2. Check duplicate inventory IDs
SELECT inventory_id, COUNT(*)
FROM silver.inventory
GROUP BY inventory_id
HAVING COUNT(*) > 1;


-- 3. Check invalid stock quantities
SELECT *
FROM silver.inventory
WHERE stock_quantity < 0
   OR reserved_quantity < 0
   OR reserved_quantity > stock_quantity;


-- 4. Verify available stock calculation
SELECT *
FROM silver.inventory
WHERE available_stock <> (stock_quantity - reserved_quantity);


-- 5. Check missing reorder levels
SELECT COUNT(*) AS missing_reorder_levels
FROM silver.inventory
WHERE reorder_level IS NULL;


-- 6. Inventory status distribution
SELECT stock_status, COUNT(*) AS total_records
FROM silver.inventory
GROUP BY stock_status
ORDER BY total_records DESC;


-- 7. Check invalid product references
SELECT i.inventory_id, i.product_id
FROM silver.inventory i
LEFT JOIN silver.products p
    ON i.product_id = p.product_id
WHERE p.product_id IS NULL;