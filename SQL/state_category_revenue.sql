
CREATE OR REPLACE VIEW vw_state_category_revenue AS
SELECT
    c.customer_state,
    COALESCE(
        t.product_category_name_english,
        'Unknown'
    ) AS product_category,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.price) AS total_revenue
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
JOIN order_items oi
    ON o.order_id = oi.order_id
JOIN products p
    ON oi.product_id = p.product_id
LEFT JOIN category_translation as t
    ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY
    c.customer_state,
    COALESCE(
        t.product_category_name_english,
        'Unknown'
    )
ORDER BY total_revenue DESC;

