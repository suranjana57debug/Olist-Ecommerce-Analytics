
WITH cte AS
(
    -- 1. Find each customer's first purchase month
    SELECT
        c.customer_unique_id,
        DATE_TRUNC(
            'month',
            MIN(o.order_purchase_timestamp)
        ) AS cohort_month
    FROM customers AS c
    JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id
),

cte_2 AS
(
    -- 2. Find each customer's active purchase months
    SELECT DISTINCT
        ct.customer_unique_id,
        ct.cohort_month,
        DATE_TRUNC(
            'month',
            o.order_purchase_timestamp
        ) AS purchase_month
    FROM cte AS ct
    JOIN customers AS c
        ON ct.customer_unique_id = c.customer_unique_id
    JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
),

cte_3 AS
(
    -- 3. Calculate cohort index
    SELECT
        customer_unique_id,
        cohort_month,
        purchase_month,
        (
            (EXTRACT(YEAR FROM purchase_month)
             - EXTRACT(YEAR FROM cohort_month)) * 12
            +
            (EXTRACT(MONTH FROM purchase_month)
             - EXTRACT(MONTH FROM cohort_month))
        ) AS cohort_index
    FROM cte_2
),

cte_4 AS
(
    -- 4. Count active customers
    SELECT
        cohort_month,
        cohort_index,
        COUNT(DISTINCT customer_unique_id) AS active_customers
    FROM cte_3
    GROUP BY cohort_month, cohort_index
),

cohort_size AS
(
    -- 5. Calculate original cohort size
    SELECT
        cohort_month,
        COUNT(DISTINCT customer_unique_id) AS total_customers
    FROM cte
    GROUP BY cohort_month
),

retention_data AS
(
    -- 6. Calculate retention percentage
    SELECT
        a.cohort_month,
        a.cohort_index,
        s.total_customers,
        a.active_customers,

        ROUND(
            a.active_customers * 100.0
            / NULLIF(s.total_customers, 0),
            2
        ) AS retention_percentage

    FROM cte_4 AS a
    JOIN cohort_size AS s
        ON a.cohort_month = s.cohort_month
)

-- 7. Create the cohort retention matrix
SELECT
    cohort_month,

    MAX(CASE
        WHEN cohort_index = 0
        THEN retention_percentage
    END) AS month_0,

    MAX(CASE
        WHEN cohort_index = 1
        THEN retention_percentage
    END) AS month_1,

    MAX(CASE
        WHEN cohort_index = 2
        THEN retention_percentage
    END) AS month_2,

    MAX(CASE
        WHEN cohort_index = 3
        THEN retention_percentage
    END) AS month_3,

    MAX(CASE
        WHEN cohort_index = 4
        THEN retention_percentage
    END) AS month_4,

    MAX(CASE
        WHEN cohort_index = 5
        THEN retention_percentage
    END) AS month_5,

    MAX(CASE
        WHEN cohort_index = 6
        THEN retention_percentage
    END) AS month_6,

    MAX(CASE
        WHEN cohort_index = 7
        THEN retention_percentage
    END) AS month_7,

    MAX(CASE
        WHEN cohort_index = 8
        THEN retention_percentage
    END) AS month_8,

    MAX(CASE
        WHEN cohort_index = 9
        THEN retention_percentage
    END) AS month_9,

    MAX(CASE
        WHEN cohort_index = 10
        THEN retention_percentage
    END) AS month_10,

    MAX(CASE
        WHEN cohort_index = 11
        THEN retention_percentage
    END) AS month_11,

    MAX(CASE
        WHEN cohort_index = 12
        THEN retention_percentage
    END) AS month_12

FROM retention_data
GROUP BY cohort_month
ORDER BY cohort_month;

