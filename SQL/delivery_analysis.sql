
CREATE OR REPLACE VIEW vw_delivery_performance AS

WITH delivery_details AS
(
    SELECT
        order_id,

        DATE_TRUNC(
            'month',
            order_purchase_timestamp
        ) AS order_month,

        order_status,

        EXTRACT(EPOCH FROM (
            order_delivered_customer_date -
            order_purchase_timestamp
        )) / 86400.0 AS delivery_days,

        EXTRACT(EPOCH FROM (
            order_estimated_delivery_date -
            order_purchase_timestamp
        )) / 86400.0 AS estimated_delivery_days,

        EXTRACT(EPOCH FROM (
            order_delivered_customer_date -
            order_estimated_delivery_date
        )) / 86400.0 AS delay_days

    FROM orders
),

monthly_summary AS
(
    SELECT
        order_month,

        COUNT(*) AS total_orders,

        COUNT(*) FILTER (
            WHERE order_status = 'delivered'
        ) AS delivered_orders,

        COUNT(*) FILTER (
            WHERE order_status = 'canceled'
        ) AS canceled_orders,

        COUNT(*) FILTER (
            WHERE order_status = 'unavailable'
        ) AS unavailable_orders,

        COUNT(*) FILTER (
            WHERE order_status = 'delivered'
              AND delay_days IS NOT NULL
        ) AS delivered_orders_with_dates,

        COUNT(*) FILTER (
            WHERE order_status = 'delivered'
              AND delay_days <= 0
        ) AS ontime_orders,

        COUNT(*) FILTER (
            WHERE order_status = 'delivered'
              AND delay_days > 0
        ) AS late_orders,

        ROUND(
            AVG(delivery_days) FILTER (
                WHERE order_status = 'delivered'
            )::numeric, 2
        ) AS average_delivery_days,

        ROUND(
            AVG(estimated_delivery_days) FILTER (
                WHERE order_status = 'delivered'
            )::numeric, 2
        ) AS average_estimated_delivery_days,

        ROUND(
            AVG(delay_days) FILTER (
                WHERE order_status = 'delivered'
            )::numeric, 2
        ) AS average_delay_vs_estimate_days,

        ROUND(
            AVG(delay_days) FILTER (
                WHERE order_status = 'delivered'
                  AND delay_days > 0
            )::numeric, 2
        ) AS average_late_delay_days,

        ROUND(
            MAX(delay_days) FILTER (
                WHERE order_status = 'delivered'
                  AND delay_days > 0
            )::numeric, 2
        ) AS maximum_late_delay_days

    FROM delivery_details
    GROUP BY order_month
),

delivery_metrics AS
(
    SELECT
        *,

        ROUND(
            ontime_orders * 100.0 /
            NULLIF(delivered_orders_with_dates, 0),
            2
        ) AS ontime_delivery_percentage,

        ROUND(
            late_orders * 100.0 /
            NULLIF(delivered_orders_with_dates, 0),
            2
        ) AS late_delivery_percentage

    FROM monthly_summary
),

delivery_trends AS
(
    SELECT
        *,

        ROUND(
            average_delivery_days -
            LAG(average_delivery_days) OVER (
                ORDER BY order_month
            ),
            2
        ) AS mom_change_delivery_days,

        DENSE_RANK() OVER (
            ORDER BY average_delivery_days DESC
        ) AS slowest_delivery_month_rank

    FROM delivery_metrics
)

SELECT *
FROM delivery_trends;





SELECT *
FROM vw_delivery_performance
ORDER BY order_month;






