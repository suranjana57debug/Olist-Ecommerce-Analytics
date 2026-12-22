
-- ============================================================
-- PROJECT: CUSTOMER 360 - E-COMMERCE BUSINESS ANALYTICS
-- ASSIGNMENT 08: PRODUCT & CATEGORY PERFORMANCE ANALYSIS
-- DATABASE: Customers_360
-- SQL: PostgreSQL
--
-- Business objectives:
-- 1. Analyse revenue by product category.
-- 2. Identify the top 10 revenue-generating products.
-- 3. Analyse category sales volume.
-- 4. Calculate average selling price by category.
-- 5. Calculate each category's contribution to total revenue.
--
-- Filters:
-- Only delivered orders are included.
-- Product revenue = order_items.price
-- Freight charges are excluded.
-- ============================================================


-- ============================================================
-- 1. REVENUE BY PRODUCT CATEGORY
-- Business question:
-- Which product categories generate the highest revenue?
-- ============================================================

CREATE OR REPLACE VIEW vw_category_revenue AS

SELECT
    ct.product_category_name_english AS product_category,

    SUM(oi.price) AS total_revenue,

    COUNT(*) AS total_items_sold,

    DENSE_RANK() OVER (
        ORDER BY SUM(oi.price) DESC
    ) AS revenue_rank

FROM orders AS o

JOIN order_items AS oi
    ON o.order_id = oi.order_id

JOIN products AS p
    ON oi.product_id = p.product_id

JOIN category_translation AS ct
    ON p.product_category_name = ct.product_category_name

WHERE o.order_status = 'delivered'

GROUP BY ct.product_category_name_english;


-- ============================================================
-- 2. TOP 10 REVENUE-GENERATING PRODUCTS
-- Business question:
-- Which individual products generate the highest revenue?
-- ============================================================

CREATE OR REPLACE VIEW vw_top_10_products AS

WITH product_revenue AS
(
    SELECT
        p.product_id,

        ct.product_category_name_english AS product_category,

        COUNT(*) AS number_of_items_sold,

        SUM(oi.price) AS total_revenue

    FROM orders AS o

    JOIN order_items AS oi
        ON o.order_id = oi.order_id

    JOIN products AS p
        ON oi.product_id = p.product_id

    JOIN category_translation AS ct
        ON p.product_category_name = ct.product_category_name

    WHERE o.order_status = 'delivered'

    GROUP BY
        p.product_id,
        ct.product_category_name_english
),

product_ranking AS
(
    SELECT
        *,

        DENSE_RANK() OVER (
            ORDER BY total_revenue DESC
        ) AS product_revenue_rank

    FROM product_revenue
)

SELECT
    product_id,
    product_category,
    number_of_items_sold,
    total_revenue,
    product_revenue_rank

FROM product_ranking

WHERE product_revenue_rank <= 10;


-- ============================================================
-- 3. CATEGORY SALES VOLUME
-- Business question:
-- Which categories sell the highest number of items?
-- ============================================================

CREATE OR REPLACE VIEW vw_category_sales_volume AS

WITH category_sales AS
(
    SELECT
        ct.product_category_name_english AS product_category,

        COUNT(*) AS total_items_sold

    FROM orders AS o

    JOIN order_items AS oi
        ON o.order_id = oi.order_id

    JOIN products AS p
        ON oi.product_id = p.product_id

    JOIN category_translation AS ct
        ON p.product_category_name = ct.product_category_name

    WHERE o.order_status = 'delivered'

    GROUP BY ct.product_category_name_english
)

SELECT
    product_category,
    total_items_sold,

    DENSE_RANK() OVER (
        ORDER BY total_items_sold DESC
    ) AS sales_volume_rank

FROM category_sales;


-- ============================================================
-- 4. AVERAGE SELLING PRICE BY CATEGORY
-- Business question:
-- Which categories have the highest and lowest average
-- selling prices?
-- ============================================================

CREATE OR REPLACE VIEW vw_category_avg_price AS

WITH category_metrics AS
(
    SELECT
        ct.product_category_name_english AS product_category,

        SUM(oi.price) AS total_revenue,

        COUNT(*) AS total_items_sold,

        AVG(oi.price) AS average_selling_price

    FROM orders AS o

    JOIN order_items AS oi
        ON o.order_id = oi.order_id

    JOIN products AS p
        ON oi.product_id = p.product_id

    JOIN category_translation AS ct
        ON p.product_category_name = ct.product_category_name

    WHERE o.order_status = 'delivered'

    GROUP BY ct.product_category_name_english
)

SELECT
    product_category,
    total_revenue,
    total_items_sold,
    average_selling_price,

    DENSE_RANK() OVER (
        ORDER BY average_selling_price DESC
    ) AS price_rank

FROM category_metrics;


-- ============================================================
-- 5. CATEGORY REVENUE CONTRIBUTION
-- Business question:
-- What percentage of total company product revenue does
-- each category contribute?
-- ============================================================

CREATE OR REPLACE VIEW vw_category_revenue_contribution AS

WITH category_revenue AS
(
    SELECT
        ct.product_category_name_english AS product_category,

        SUM(oi.price) AS total_revenue

    FROM orders AS o

    JOIN order_items AS oi
        ON o.order_id = oi.order_id

    JOIN products AS p
        ON oi.product_id = p.product_id

    JOIN category_translation AS ct
        ON p.product_category_name = ct.product_category_name

    WHERE o.order_status = 'delivered'

    GROUP BY ct.product_category_name_english
),

revenue_contribution AS
(
    SELECT
        product_category,

        total_revenue,

        SUM(total_revenue) OVER () AS company_total_revenue

    FROM category_revenue
)

SELECT
    product_category,

    total_revenue,

    company_total_revenue,

    ROUND(
        (
            total_revenue * 100.0 /
            NULLIF(company_total_revenue, 0)
        )::numeric,
        2
    ) AS revenue_contribution_percentage

FROM revenue_contribution;
