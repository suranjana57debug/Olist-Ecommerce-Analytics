
-- =========================================================
-- MASTER VIEW: PAYMENTS & CUSTOMER SATISFACTION
-- Grain: One row per payment record
-- Review data is aggregated at order level to prevent
-- duplication of payment values.
-- =========================================================

CREATE OR REPLACE VIEW vw_payment_satisfaction_master AS

WITH review_by_order AS
(
    SELECT
        order_id,

        COUNT(DISTINCT review_id) AS review_count,

        ROUND(
            AVG(review_score)::numeric,
            2
        ) AS average_review_score,

        ROUND(
            AVG(review_score)::numeric
        )::integer AS review_score,

        MAX(review_creation_date) AS review_creation_date

    FROM reviews
    GROUP BY order_id
)

SELECT
    o.order_id,
    o.order_status,

    o.order_purchase_timestamp,

    DATE_TRUNC(
        'month',
        o.order_purchase_timestamp
    )::date AS order_month,

    op.payment_sequential,
    op.payment_type,
    op.payment_installments,
    op.payment_value,

    r.review_count,
    r.average_review_score,
    r.review_score,

    r.review_creation_date,

    DATE_TRUNC(
        'month',
        r.review_creation_date
    )::date AS review_month,

    CASE
        WHEN r.average_review_score >= 4
            THEN 'Positive'
        WHEN r.average_review_score >= 3
            THEN 'Neutral'
        WHEN r.average_review_score IS NOT NULL
            THEN 'Negative'
        ELSE 'Not Reviewed'
    END AS customer_sentiment

FROM orders AS o

JOIN payments AS op
    ON o.order_id = op.order_id

LEFT JOIN review_by_order AS r
    ON o.order_id = r.order_id;
