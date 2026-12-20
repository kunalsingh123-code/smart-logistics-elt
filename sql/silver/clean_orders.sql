INSERT INTO silver.orders (
    order_id,
    customer_id,
    product_id,
    quantity,
    unit_price,
    total_amount,
    order_date,
    order_status,
    source_file,
    ingested_at,
    batch_id
)
SELECT
    TRIM(o.order_id),
    TRIM(o.customer_id),
    TRIM(o.product_id),
    o.quantity,
    ROUND(o.unit_price::NUMERIC, 2),
    ROUND(o.total_amount::NUMERIC, 2),

    CASE
        WHEN TRIM(o.order_date) ~ '^\d{4}-\d{2}-\d{2}$'
        THEN TRIM(o.order_date)::DATE
        ELSE NULL
    END,

    TRIM(o.order_status),

    o.source_file,
    o.ingested_at,
    o.batch_id

FROM bronze.orders_raw o

INNER JOIN silver.customers c
    ON TRIM(o.customer_id) = c.customer_id

INNER JOIN silver.products p
    ON TRIM(o.product_id) = p.product_id

WHERE o.order_id IS NOT NULL
  AND TRIM(o.order_id) <> ''
  AND o.quantity > 0
  AND o.unit_price IS NOT NULL
  AND o.unit_price >= 0
  AND o.total_amount IS NOT NULL
  AND o.total_amount >= 0
  AND TRIM(o.order_status) IN (
      'Delivered',
      'Shipped',
      'Processing',
      'Confirmed',
      'Pending',
      'Cancelled'
  )

  AND o.total_amount =
      ROUND(o.quantity * o.unit_price::NUMERIC, 2)

ON CONFLICT (order_id) DO NOTHING;