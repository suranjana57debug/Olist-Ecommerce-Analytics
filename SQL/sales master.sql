

-- =========================================================
-- EXECUTIVE SALES OVERVIEW - MASTER VIEW
-- View: vw_executive_sales_master
-- Grain: One row per delivered order item
-- Category labels: English translation
-- =========================================================

CREATE OR REPLACE VIEW vw_executive_sales_master AS

SELECT
    o.order_id,

    oi.order_item_id,

    o.order_purchase_timestamp,

    DATE_TRUNC(
        'month',
        o.order_purchase_timestamp
    )::date AS order_month,

    o.order_status,

    c.customer_unique_id,

    c.customer_state,

    p.product_id,

    COALESCE(
        pct.product_category_name_english::text,
        'Unknown'::text
    ) AS product_category,

    oi.price AS product_revenue,

    1::integer AS items_sold

FROM orders AS o

JOIN order_items AS oi
    ON o.order_id = oi.order_id

JOIN customers AS c
    ON o.customer_id = c.customer_id

JOIN products AS p
    ON oi.product_id = p.product_id

LEFT JOIN category_translation AS pct
    ON p.product_category_name =
       pct.product_category_name

WHERE o.order_status = 'delivered';

















