WITH recency_cte AS
(
    SELECT
        c.customer_unique_id,
        MAX(o.order_purchase_timestamp)::date AS last_purchase_date
    FROM customers AS c
    JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),

reference_date_cte AS
(
    SELECT
        MAX(order_purchase_timestamp)::date + 1 AS reference_date
    FROM orders
    WHERE order_status = 'delivered'
),

recency AS
(
    SELECT
        r.customer_unique_id,
        rd.reference_date - r.last_purchase_date AS recency_days
    FROM recency_cte AS r
    CROSS JOIN reference_date_cte AS rd
),

frequency AS
(
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS frequency
    FROM customers AS c
    JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),

monetary AS
(
    SELECT
        c.customer_unique_id,
        SUM(oi.price) AS monetary_value
    FROM customers AS c
    JOIN orders AS o
        ON c.customer_id = o.customer_id
    JOIN order_items AS oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),

rfm AS
(
    SELECT
        r.customer_unique_id,
        r.recency_days,
        f.frequency,
        m.monetary_value
    FROM recency AS r
    JOIN frequency AS f
        ON r.customer_unique_id = f.customer_unique_id
    JOIN monetary AS m
        ON r.customer_unique_id = m.customer_unique_id
),

rfm_scores AS
(
    SELECT
        *,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC) AS f_score,
        NTILE(5) OVER (ORDER BY monetary_value ASC) AS m_score
    FROM rfm
),

segmentation_name AS
(
    SELECT
        *,
        CONCAT(r_score, f_score, m_score) AS rfm_score,
        CASE
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4
                THEN 'Champions'
            WHEN r_score >= 3 AND f_score >= 4
                THEN 'Loyal Customers'
            WHEN m_score = 5
                THEN 'Big Spenders'
            WHEN r_score = 5 AND f_score = 1
                THEN 'New Customers'
            WHEN r_score <= 2 AND f_score >= 3
                THEN 'At Risk'
            WHEN r_score = 1 AND f_score <= 2
                THEN 'Hibernating'
            WHEN r_score >= 4 AND f_score BETWEEN 2 AND 3
                THEN 'Potential Loyalists'
            ELSE 'Others'
        END AS segmentation
    FROM rfm_scores
),

segment_revenue AS
(
    SELECT
        s.segmentation,
        SUM(oi.price) AS total_revenue,
        COUNT(DISTINCT s.customer_unique_id) AS total_customers
    FROM segmentation_name AS s
    JOIN customers AS c
        ON s.customer_unique_id = c.customer_unique_id
    JOIN orders AS o
        ON c.customer_id = o.customer_id
    JOIN order_items AS oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY s.segmentation
),

overall_revenue AS
(
    SELECT
        SUM(total_revenue) AS company_revenue
    FROM segment_revenue
)

SELECT
    sr.segmentation,
    sr.total_customers,
    ROUND(sr.total_revenue::numeric, 2) AS total_revenue,
    ROUND(
        sr.total_revenue * 100.0 /
        NULLIF(orv.company_revenue, 0),
        2
    ) AS revenue_contribution_percentage
FROM segment_revenue AS sr
CROSS JOIN overall_revenue AS orv
ORDER BY total_revenue DESC;