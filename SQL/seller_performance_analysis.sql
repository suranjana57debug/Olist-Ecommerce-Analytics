
-- ============================================================
-- PROJECT: CUSTOMERS_360
-- ASSIGNMENT 09: SELLER PERFORMANCE ANALYSIS
-- DATABASE: PostgreSQL
--
-- ANALYSES:
-- 1. Seller Revenue Analysis
-- 2. Seller Sales Volume Analysis
-- 3. Seller Delivery Performance
-- 4. Seller Customer Satisfaction
--
-- Revenue = order_items.price
-- Freight is excluded.
-- Delivered orders are considered.
-- ============================================================


-- ============================================================
-- TASK 1: SELLER REVENUE ANALYSIS
-- Business question:
-- Which sellers generate the highest product revenue?
-- ============================================================

WITH seller_details AS
(
    SELECT
        s.seller_id,

        SUM(oi.price) AS total_revenue_generated,

        COUNT(DISTINCT o.order_id) AS orders_handled,

        COUNT(oi.order_item_id) AS items_sold

    FROM sellers AS s

    JOIN order_items AS oi
        ON s.seller_id = oi.seller_id

    JOIN orders AS o
        ON oi.order_id = o.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY s.seller_id
),

ranking AS
(
    SELECT
        *,

        DENSE_RANK() OVER (
            ORDER BY total_revenue_generated DESC
        ) AS seller_revenue_rank

    FROM seller_details
)

SELECT
    seller_id,
    LEFT(seller_id, 8) AS seller_id_short,

    ROUND(total_revenue_generated::numeric, 2)
        AS total_revenue_generated,

    orders_handled,
    items_sold,
    seller_revenue_rank

FROM ranking

WHERE seller_revenue_rank <= 10

ORDER BY seller_revenue_rank;


-- ============================================================
-- TASK 2: SELLER SALES VOLUME ANALYSIS
-- Business question:
-- Which sellers sell the highest number of items?
-- ============================================================

WITH seller_details AS
(
    SELECT
        s.seller_id,

        COUNT(oi.order_item_id) AS items_sold,

        SUM(oi.price) AS total_revenue_generated,

        COUNT(DISTINCT o.order_id) AS orders_handled

    FROM sellers AS s

    JOIN order_items AS oi
        ON s.seller_id = oi.seller_id

    JOIN orders AS o
        ON oi.order_id = o.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY s.seller_id
),

ranking AS
(
    SELECT
        *,

        DENSE_RANK() OVER (
            ORDER BY items_sold DESC
        ) AS sales_volume_rank

    FROM seller_details
)

SELECT
    seller_id,
    LEFT(seller_id, 8) AS seller_id_short,
    items_sold,

    ROUND(total_revenue_generated::numeric, 2)
        AS total_revenue_generated,

    orders_handled,
    sales_volume_rank

FROM ranking

WHERE sales_volume_rank <= 10

ORDER BY sales_volume_rank;


-- ============================================================
-- TASK 3: SELLER DELIVERY PERFORMANCE
-- Business question:
-- Which sellers have the best and worst delivery outcomes
-- for orders containing their products?
-- ============================================================

WITH seller_order_details AS
(
    -- One record per seller per order
    SELECT DISTINCT
        s.seller_id,
        o.order_id,

        EXTRACT(
            EPOCH FROM (
                o.order_delivered_customer_date
                - o.order_purchase_timestamp
            )
        ) / 86400.0 AS delivery_time,

        EXTRACT(
            EPOCH FROM (
                o.order_delivered_customer_date
                - o.order_estimated_delivery_date
            )
        ) / 86400.0 AS delivery_delay

    FROM sellers AS s

    JOIN order_items AS oi
        ON s.seller_id = oi.seller_id

    JOIN orders AS o
        ON oi.order_id = o.order_id

    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
),

seller_metrics AS
(
    SELECT
        seller_id,

        COUNT(DISTINCT order_id) AS delivered_orders,

        ROUND(AVG(delivery_time)::numeric, 2)
            AS average_delivery_time_days,

        COUNT(DISTINCT order_id)
            FILTER (WHERE delivery_delay <= 0)
            AS on_time_orders,

        COUNT(DISTINCT order_id)
            FILTER (WHERE delivery_delay > 0)
            AS late_orders

    FROM seller_order_details

    GROUP BY seller_id
)

SELECT
    seller_id,
    LEFT(seller_id, 8) AS seller_id_short,
    delivered_orders,
    average_delivery_time_days,
    on_time_orders,
    late_orders,

    ROUND(
        on_time_orders * 100.0 /
        NULLIF(delivered_orders, 0), 2
    ) AS on_time_delivery_percentage,

    ROUND(
        late_orders * 100.0 /
        NULLIF(delivered_orders, 0), 2
    ) AS late_delivery_percentage

FROM seller_metrics

ORDER BY on_time_delivery_percentage DESC;


-- ============================================================
-- TASK 4: SELLER CUSTOMER SATISFACTION
-- Business question:
-- Which sellers receive the highest customer review scores?
--
-- IMPORTANT:
-- Only orders containing exactly one distinct seller
-- are included to avoid attributing an order-level review
-- to multiple sellers.
-- ============================================================

WITH order_seller_mapping AS
(
    SELECT
        order_id,
        MIN(seller_id) AS seller_id

    FROM order_items

    GROUP BY order_id

    HAVING COUNT(DISTINCT seller_id) = 1
),

seller_reviews AS
(
    SELECT
        osm.seller_id,
        r.review_id,
        r.review_score

    FROM order_seller_mapping AS osm

    JOIN orders AS o
        ON osm.order_id = o.order_id

    JOIN reviews AS r
        ON o.order_id = r.order_id

    WHERE o.order_status = 'delivered'
      AND r.review_score IS NOT NULL
),

seller_metrics AS
(
    SELECT
        seller_id,

        COUNT(DISTINCT review_id) AS total_reviews,

        ROUND(AVG(review_score)::numeric, 2)
            AS average_review_score,

        COUNT(DISTINCT review_id)
            FILTER (WHERE review_score >= 4)
            AS positive_reviews,

        COUNT(DISTINCT review_id)
            FILTER (WHERE review_score <= 3)
            AS negative_reviews

    FROM seller_reviews

    GROUP BY seller_id
),

seller_ranking AS
(
    SELECT
        *,

        DENSE_RANK() OVER (
            ORDER BY average_review_score DESC
        ) AS satisfaction_rank

    FROM seller_metrics
)

SELECT
    seller_id,
    LEFT(seller_id, 8) AS seller_id_short,
    total_reviews,
    average_review_score,
    positive_reviews,
    negative_reviews,

    ROUND(
        positive_reviews * 100.0 /
        NULLIF(total_reviews, 0), 2
    ) AS positive_review_percentage,

    satisfaction_rank

FROM seller_ranking

ORDER BY satisfaction_rank, total_reviews DESC;


-- ============================================================
-- END OF ASSIGNMENT 09
-- ============================================================

