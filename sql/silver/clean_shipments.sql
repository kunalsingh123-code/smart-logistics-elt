INSERT INTO silver.shipments (
    shipment_id,
    order_id,
    warehouse_id,
    warehouse_city,
    warehouse_state,
    transport_partner,
    tracking_number,
    dispatch_date,
    expected_delivery_date,
    delivery_date,
    delivery_status,
    delivery_attempts,
    source_file,
    ingested_at,
    batch_id
)
SELECT
    TRIM(s.shipment_id),
    TRIM(s.order_id),
    TRIM(s.warehouse_id),
    TRIM(s.warehouse_city),
    TRIM(s.warehouse_state),
    TRIM(s.transport_partner),
    TRIM(s.tracking_number),

    CASE
        WHEN TRIM(s.dispatch_date) ~ '^\d{4}-\d{2}-\d{2}$'
        THEN TRIM(s.dispatch_date)::DATE
        ELSE NULL
    END,

    CASE
        WHEN TRIM(s.expected_delivery_date) ~ '^\d{4}-\d{2}-\d{2}$'
        THEN TRIM(s.expected_delivery_date)::DATE
        ELSE NULL
    END,

    CASE
        WHEN TRIM(s.delivery_date) ~ '^\d{4}-\d{2}-\d{2}$'
        THEN TRIM(s.delivery_date)::DATE
        ELSE NULL
    END,

    TRIM(s.delivery_status),
    s.delivery_attempts,
    s.source_file,
    s.ingested_at,
    s.batch_id

FROM bronze.shipments_raw s

INNER JOIN silver.orders o
    ON TRIM(s.order_id) = o.order_id

WHERE s.shipment_id IS NOT NULL
  AND TRIM(s.shipment_id) <> ''
  AND s.order_id IS NOT NULL
  AND TRIM(s.order_id) <> ''
  AND s.warehouse_id IS NOT NULL
  AND TRIM(s.warehouse_id) <> ''
  AND s.delivery_attempts >= 0

  AND TRIM(s.delivery_status) IN (
      'Delivered',
      'In Transit',
      'Out for Delivery',
      'Failed'
  )

  AND (
      TRIM(s.delivery_status) <> 'Delivered'
      OR (
          s.delivery_date IS NOT NULL
          AND TRIM(s.delivery_date) ~ '^\d{4}-\d{2}-\d{2}$'
      )
  )

ON CONFLICT (shipment_id) DO NOTHING;