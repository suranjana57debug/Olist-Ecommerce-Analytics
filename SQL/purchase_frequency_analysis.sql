WITH delivered_orders AS
(
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_delivered_orders
    FROM customers AS c
    JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),

frequency_distribution AS
(
    SELECT
        total_delivered_orders,
        COUNT(*) AS customers_count
    FROM delivered_orders
    GROUP BY total_delivered_orders
)

SELECT
    total_delivered_orders,
    customers_count,

    ROUND(
        customers_count * 100.0 /
        NULLIF(SUM(customers_count) OVER (), 0),
        2
    ) AS customer_percentage

FROM frequency_distribution
ORDER BY total_delivered_orders;


