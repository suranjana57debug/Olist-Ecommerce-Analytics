
-- Product & Seller Performance Master View
-- Grain: One row per order item
-- Revenue: Product price only; freight is kept separate
-- Scope: Delivered orders

CREATE OR REPLACE VIEW vw_product_seller_master AS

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
        NULLIF(p.product_category_name, ''),
        'Unknown'
    ) AS product_category,

    oi.price AS product_revenue,
    oi.freight_value,

    oi.seller_id,
    s.seller_state,

    1 AS items_sold

FROM orders o

JOIN order_items oi
    ON o.order_id = oi.order_id

JOIN customers c
    ON o.customer_id = c.customer_id

JOIN products p
    ON oi.product_id = p.product_id

JOIN sellers s
    ON oi.seller_id = s.seller_id

WHERE o.order_status = 'delivered';
