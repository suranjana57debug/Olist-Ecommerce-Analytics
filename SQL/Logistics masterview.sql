
-- ============================================================
-- MASTER VIEW: DELIVERY, LOGISTICS & FREIGHT PERFORMANCE
-- View name: vw_delivery_logistics_master
-- Grain: One row per order
-- Freight and item quantities aggregated at order level
-- ============================================================

CREATE OR REPLACE VIEW vw_delivery_logistics_master AS

WITH order_freight AS
(
    SELECT
        order_id,

        COUNT(*) AS total_items,

        COUNT(DISTINCT seller_id) AS total_sellers,

        ROUND(
            SUM(freight_value)::numeric,
            2
        ) AS total_freight_value

    FROM order_items
    GROUP BY order_id
)

SELECT
    o.order_id,

    o.order_status,

    o.order_purchase_timestamp,

    DATE_TRUNC(
        'month',
        o.order_purchase_timestamp
    )::date AS order_month,

    c.customer_unique_id,

    c.customer_state,

    o.order_estimated_delivery_date,

    o.order_delivered_carrier_date,

    o.order_delivered_customer_date,

    -- Actual delivery duration in days
    CASE
        WHEN o.order_status = 'delivered'
         AND o.order_delivered_customer_date IS NOT NULL
         AND o.order_purchase_timestamp IS NOT NULL
         AND o.order_delivered_customer_date >=
             o.order_purchase_timestamp
        THEN ROUND(
            (
                EXTRACT(
                    EPOCH FROM (
                        o.order_delivered_customer_date -
                        o.order_purchase_timestamp
                    )
                ) / 86400.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS actual_delivery_days,

    -- Estimated delivery duration in days
    CASE
        WHEN o.order_estimated_delivery_date IS NOT NULL
         AND o.order_purchase_timestamp IS NOT NULL
         AND o.order_estimated_delivery_date >=
             o.order_purchase_timestamp
        THEN ROUND(
            (
                EXTRACT(
                    EPOCH FROM (
                        o.order_estimated_delivery_date -
                        o.order_purchase_timestamp
                    )
                ) / 86400.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS estimated_delivery_days,

    -- Positive value means late; negative means early
    CASE
        WHEN o.order_status = 'delivered'
         AND o.order_delivered_customer_date IS NOT NULL
         AND o.order_estimated_delivery_date IS NOT NULL
         AND o.order_delivered_customer_date >=
             o.order_purchase_timestamp
        THEN ROUND(
            (
                EXTRACT(
                    EPOCH FROM (
                        o.order_delivered_customer_date -
                        o.order_estimated_delivery_date
                    )
                ) / 86400.0
            )::numeric,
            2
        )
        ELSE NULL
    END AS delivery_delay_days,

    -- Delivery classification
    CASE
        WHEN o.order_status <> 'delivered'
            THEN 'Not Delivered'

        WHEN o.order_delivered_customer_date IS NULL
          OR o.order_estimated_delivery_date IS NULL
            THEN 'Date Missing'

        WHEN o.order_delivered_customer_date <
             o.order_purchase_timestamp
            THEN 'Invalid Dates'

        WHEN o.order_delivered_customer_date <=
             o.order_estimated_delivery_date
            THEN 'On Time'

        ELSE 'Late'
    END AS delivery_status,

    COALESCE(
        f.total_items,
        0
    ) AS total_items,

    COALESCE(
        f.total_sellers,
        0
    ) AS total_sellers,

    COALESCE(
        f.total_freight_value,
        0
    ) AS total_freight_value

FROM orders AS o

LEFT JOIN customers AS c
    ON o.customer_id = c.customer_id

LEFT JOIN order_freight AS f
    ON o.order_id = f.order_id;









