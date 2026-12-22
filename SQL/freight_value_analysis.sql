
CREATE OR REPLACE VIEW vw_freight_analysis AS

WITH order_details AS
(
    SELECT
        o.order_id,
        c.customer_state,
        SUM(oi.price) AS product_value,
        SUM(oi.freight_value) AS freight_cost,
        SUM(oi.price + oi.freight_value) AS total_order_value

    FROM orders AS o

    JOIN customers AS c
        ON o.customer_id = c.customer_id

    JOIN order_items AS oi
        ON o.order_id = oi.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY
        o.order_id,
        c.customer_state
),

order_analysis AS
(
    SELECT
        'Order'::text AS analysis_level,
        order_id::text AS analysis_key,
        customer_state,
        NULL::text AS product_category,

        1::bigint AS total_orders,

        product_value AS total_product_revenue,
        freight_cost AS total_freight_cost,
        total_order_value,

        ROUND(
            freight_cost::numeric /
            NULLIF(total_order_value, 0) * 100,
            2
        ) AS freight_percentage,

        ROUND(
            freight_cost::numeric /
            NULLIF(product_value, 0) * 100,
            2
        ) AS freight_to_product_revenue_percentage,

        CASE
            WHEN product_value < 100 THEN 'Low Value'
            WHEN product_value < 500 THEN 'Medium Value'
            ELSE 'High Value'
        END AS order_value_segment

    FROM order_details
),

category_analysis AS
(
    SELECT
        'Category'::text AS analysis_level,
        pct.product_category_name_english::text AS analysis_key,
        NULL::text AS customer_state,
        pct.product_category_name_english::text AS product_category,

        COUNT(DISTINCT o.order_id)::bigint AS total_orders,

        SUM(oi.price) AS total_product_revenue,
        SUM(oi.freight_value) AS total_freight_cost,
        SUM(oi.price + oi.freight_value) AS total_order_value,

        ROUND(
            SUM(oi.freight_value)::numeric /
            NULLIF(SUM(oi.price + oi.freight_value), 0) * 100,
            2
        ) AS freight_percentage,

        ROUND(
            SUM(oi.freight_value)::numeric /
            NULLIF(SUM(oi.price), 0) * 100,
            2
        ) AS freight_to_product_revenue_percentage,

        NULL::text AS order_value_segment

    FROM orders AS o

    JOIN order_items AS oi
        ON o.order_id = oi.order_id

    JOIN products AS p
        ON oi.product_id = p.product_id

    JOIN category_translation AS pct
        ON p.product_category_name = pct.product_category_name

    WHERE o.order_status = 'delivered'

    GROUP BY pct.product_category_name_english
),

state_analysis AS
(
    SELECT
        'State'::text AS analysis_level,
        c.customer_state::text AS analysis_key,
        c.customer_state,
        NULL::text AS product_category,

        COUNT(DISTINCT o.order_id)::bigint AS total_orders,

        SUM(oi.price) AS total_product_revenue,
        SUM(oi.freight_value) AS total_freight_cost,
        SUM(oi.price + oi.freight_value) AS total_order_value,

        ROUND(
            SUM(oi.freight_value)::numeric /
            NULLIF(SUM(oi.price + oi.freight_value), 0) * 100,
            2
        ) AS freight_percentage,

        ROUND(
            SUM(oi.freight_value)::numeric /
            NULLIF(SUM(oi.price), 0) * 100,
            2
        ) AS freight_to_product_revenue_percentage,

        NULL::text AS order_value_segment

    FROM orders AS o

    JOIN customers AS c
        ON o.customer_id = c.customer_id

    JOIN order_items AS oi
        ON o.order_id = oi.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY c.customer_state
)

SELECT * FROM order_analysis

UNION ALL

SELECT * FROM category_analysis

UNION ALL

SELECT * FROM state_analysis;






SELECT *
FROM vw_freight_analysis;





