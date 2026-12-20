-- 1. Check duplicate customer IDs
SELECT customer_id, COUNT(*)
FROM silver.customers
GROUP BY customer_id
HAVING COUNT(*) > 1;


-- 2. Check missing mandatory fields
SELECT COUNT(*) AS missing_required_fields
FROM silver.customers
WHERE customer_id IS NULL
   OR customer_name IS NULL;


-- 3. Check invalid email formats
SELECT customer_id, email
FROM silver.customers
WHERE email IS NOT NULL
  AND email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$';


-- 4. Check missing emails
SELECT COUNT(*) AS missing_emails
FROM silver.customers
WHERE email IS NULL;


-- 5. Verify total Silver customers
SELECT COUNT(*) AS total_silver_customers
FROM silver.customers;