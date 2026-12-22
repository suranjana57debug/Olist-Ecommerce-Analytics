
WITH first_cte AS
(
    SELECT
        c.customer_id,
        c.customer_unique_id,
        o.order_id
    FROM customers AS c
    JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
),

actual_table AS
(
    SELECT
        customer_unique_id,
        COUNT(order_id) OVER (
            PARTITION BY customer_unique_id
        ) AS total_orders
    FROM first_cte
)

SELECT DISTINCT
    customer_unique_id,
    total_orders
FROM actual_table
ORDER BY total_orders DESC;
