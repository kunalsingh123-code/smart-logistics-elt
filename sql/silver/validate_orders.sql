-- 1. Total valid orders
SELECT COUNT(*) AS total_orders
FROM silver.orders;


-- 2. Check duplicate order IDs
SELECT order_id, COUNT(*)
FROM silver.orders
GROUP BY order_id
HAVING COUNT(*) > 1;


-- 3. Check invalid quantities and prices
SELECT *
FROM silver.orders
WHERE quantity <= 0
   OR unit_price < 0
   OR total_amount < 0;


-- 4. Verify total amount calculation
SELECT *
FROM silver.orders
WHERE total_amount <>
      ROUND(quantity * unit_price, 2);


-- 5. Check invalid customer references
SELECT o.order_id, o.customer_id
FROM silver.orders o
LEFT JOIN silver.customers c
    ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;


-- 6. Check invalid product references
SELECT o.order_id, o.product_id
FROM silver.orders o
LEFT JOIN silver.products p
    ON o.product_id = p.product_id
WHERE p.product_id IS NULL;


-- 7. Order status distribution
SELECT order_status, COUNT(*) AS total_orders
FROM silver.orders
GROUP BY order_status
ORDER BY total_orders DESC;


-- 8. Check missing order dates
SELECT COUNT(*) AS missing_order_dates
FROM silver.orders
WHERE order_date IS NULL;