
CREATE OR REPLACE VIEW vw_review_analysis AS

WITH payment_details AS
(
    SELECT
        order_id,

        STRING_AGG(
            DISTINCT payment_type,
            ', ' ORDER BY payment_type
        ) AS payment_methods,

        SUM(payment_value) AS total_payment_value

    FROM payments
    GROUP BY order_id
),

review_details AS
(
    SELECT DISTINCT
        review_id,
        order_id,
        review_score,
        review_creation_date,
        review_answer_timestamp

    FROM reviews
    WHERE review_score IS NOT NULL
),

review_analysis AS
(
    SELECT
        r.review_id,
        r.order_id,
        r.review_score,
        r.review_creation_date,
        r.review_answer_timestamp,

        DATE_TRUNC(
            'month',
            o.order_purchase_timestamp
        ) AS order_month,

        o.order_status,

        p.payment_methods,
        p.total_payment_value,

        EXTRACT(EPOCH FROM (
            o.order_delivered_customer_date -
            o.order_purchase_timestamp
        )) / 86400.0 AS actual_delivery_days,

        EXTRACT(EPOCH FROM (
            o.order_estimated_delivery_date -
            o.order_purchase_timestamp
        )) / 86400.0 AS estimated_delivery_days,

        EXTRACT(EPOCH FROM (
            o.order_delivered_customer_date -
            o.order_estimated_delivery_date
        )) / 86400.0 AS delivery_delay_days

    FROM review_details AS r

    JOIN orders AS o
        ON r.order_id = o.order_id

    LEFT JOIN payment_details AS p
        ON o.order_id = p.order_id
),

final_analysis AS
(
    SELECT
        *,

        CASE
            WHEN review_score IN (4, 5)
                THEN 'Positive'
            WHEN review_score = 3
                THEN 'Neutral'
            WHEN review_score IN (1, 2)
                THEN 'Negative'
        END AS customer_sentiment,

        CASE
            WHEN order_status <> 'delivered'
                THEN 'Not Delivered'

            WHEN delivery_delay_days IS NULL
                THEN 'Unknown'

            WHEN delivery_delay_days <= 0
                THEN 'On-time'

            ELSE 'Late'
        END AS delivery_status

    FROM review_analysis
)

SELECT *
FROM final_analysis;
SELECT *
FROM vw_review_analysis
LIMIT 100;
    