-- 1. Total shipments
SELECT COUNT(*) AS total_shipments
FROM silver.shipments;


-- 2. Check duplicate shipment IDs
SELECT shipment_id, COUNT(*)
FROM silver.shipments
GROUP BY shipment_id
HAVING COUNT(*) > 1;


-- 3. Check invalid delivery attempts
SELECT *
FROM silver.shipments
WHERE delivery_attempts < 0;


-- 4. Check invalid delivery statuses
SELECT *
FROM silver.shipments
WHERE delivery_status NOT IN (
    'Delivered',
    'In Transit',
    'Out for Delivery',
    'Failed'
);


-- 5. Check delivered shipments without delivery dates
SELECT *
FROM silver.shipments
WHERE delivery_status = 'Delivered'
  AND delivery_date IS NULL;


-- 6. Check invalid order references
SELECT s.shipment_id, s.order_id
FROM silver.shipments s
LEFT JOIN silver.orders o
    ON s.order_id = o.order_id
WHERE o.order_id IS NULL;


-- 7. Delivery status distribution
SELECT delivery_status, COUNT(*) AS total_shipments
FROM silver.shipments
GROUP BY delivery_status
ORDER BY total_shipments DESC;


-- 8. Delivery partner performance
SELECT
    transport_partner,
    COUNT(*) AS total_shipments,
    COUNT(*) FILTER (
        WHERE delivery_status = 'Delivered'
    ) AS delivered_shipments
FROM silver.shipments
GROUP BY transport_partner
ORDER BY total_shipments DESC;