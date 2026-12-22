

CREATE OR REPLACE VIEW vw_customer_360_master AS

WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,
        DATE_TRUNC('month', o.order_purchase_timestamp)::date
            AS order_month,
        SUM(oi.price) AS order_revenue
    FROM orders o
    JOIN customers c
        ON o.customer_id = c.customer_id
    JOIN order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp
),

customer_month AS (
    SELECT
        customer_unique_id,
        order_month,
        COUNT(DISTINCT order_id) AS monthly_orders,
        SUM(order_revenue) AS monthly_revenue
    FROM customer_orders
    GROUP BY customer_unique_id, order_month
),

customer_lifetime AS (
    SELECT
        customer_unique_id,
        MIN(order_month) AS cohort_month,
        COUNT(DISTINCT order_id) AS lifetime_orders,
        SUM(order_revenue) AS total_lifetime_revenue
    FROM customer_orders
    GROUP BY customer_unique_id
),

cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_size
    FROM customer_lifetime
    GROUP BY cohort_month
)

SELECT
    cm.customer_unique_id,

    cm.order_month,
    cl.cohort_month,

    (
        (EXTRACT(YEAR FROM cm.order_month) -
         EXTRACT(YEAR FROM cl.cohort_month)) * 12
        +
        (EXTRACT(MONTH FROM cm.order_month) -
         EXTRACT(MONTH FROM cl.cohort_month))
    )::integer AS cohort_index,

    cs.cohort_size,

    1 AS active_customers,

    ROUND(
        100.0 / NULLIF(cs.cohort_size, 0),
        2
    ) AS retention_percentage,

    rfm.customer_segment,
    rfm.rfm_total_score,
    rfm.recency_score,
    rfm.frequency_score,
    rfm.monetary_score,

    CASE
        WHEN cm.order_month = cl.cohort_month
        THEN 'New Customer'
        ELSE 'Returning Customer'
    END AS customer_type,

    CASE
        WHEN cl.lifetime_orders > 1
        THEN 'Repeat Customer'
        ELSE 'One-time Customer'
    END AS purchase_type,

    cm.monthly_orders,
    cm.monthly_revenue,

    cl.lifetime_orders,
    cl.total_lifetime_revenue,

    ROUND(
        cl.total_lifetime_revenue /
        NULLIF(cl.lifetime_orders, 0),
        2
    ) AS average_order_value

FROM customer_month cm

JOIN customer_lifetime cl
    ON cm.customer_unique_id = cl.customer_unique_id

JOIN cohort_sizes cs
    ON cl.cohort_month = cs.cohort_month

LEFT JOIN vw_customer_segmentation rfm
    ON cm.customer_unique_id = rfm.customer_unique_id;















SELECT *
FROM vw_customer_360_master
LIMIT 10;

SELECT COUNT(*)
FROM vw_customer_360_master;







	
