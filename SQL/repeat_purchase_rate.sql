
WITH cte AS
(
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS total_orders
    FROM customers AS c
    JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id
),

customer_metrics AS
(
    SELECT
        COUNT(*) AS total_unique_customers,

        COUNT(*) FILTER (
            WHERE total_orders > 1
        ) AS repeat_customers

    FROM cte
)

SELECT
    total_unique_customers,
    repeat_customers,

    ROUND(
        repeat_customers * 100.0 /
        NULLIF(total_unique_customers, 0),
        2
    ) AS repeat_purchase_rate

FROM customer_metrics;
