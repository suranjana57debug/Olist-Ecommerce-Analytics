
WITH product_totals AS
(
    SELECT
        order_id,
        SUM(price) AS product_revenue,
        SUM(freight_value) AS freight_revenue
    FROM order_items
    GROUP BY order_id
),

monthly_revenue AS
(
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(p.product_revenue) AS product_revenue,
        SUM(p.freight_revenue) AS freight_revenue
    FROM orders AS o
    JOIN product_totals AS p
        ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY DATE_TRUNC('month', o.order_purchase_timestamp)
),

revenue_with_lag AS
(
    SELECT
        month,
        total_orders,
        product_revenue,
        freight_revenue,

        LAG(product_revenue) OVER (
            ORDER BY month
        ) AS previous_month_revenue

    FROM monthly_revenue
)

SELECT
    month,
    total_orders,
    product_revenue,
    freight_revenue,
    previous_month_revenue,

    ROUND(
        (
            (product_revenue - previous_month_revenue)
            / NULLIF(previous_month_revenue, 0)
        ) * 100,
        2
    ) AS mom_growth_percent

FROM revenue_with_lag
ORDER BY month;
