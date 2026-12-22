
CREATE OR REPLACE VIEW vw_payment_analysis AS

WITH delivered_payments AS
(
    SELECT
        p.order_id,
        p.payment_sequential,
        p.payment_type,
        p.payment_installments,
        p.payment_value

    FROM payments AS p

    JOIN orders AS o
        ON p.order_id = o.order_id

    WHERE o.order_status = 'delivered'
),

payment_method_summary AS
(
    SELECT
        payment_type,

        COUNT(*) AS total_payment_records,

        COUNT(DISTINCT order_id) AS total_orders,

        SUM(payment_value) AS total_payment_value,

        ROUND(
            AVG(payment_value)::numeric, 2
        ) AS average_payment_value,

        ROUND(
            AVG(payment_installments)::numeric, 2
        ) AS average_installments,

        MAX(payment_installments) AS maximum_installments

    FROM delivered_payments

    GROUP BY payment_type
),

payment_method_analysis AS
(
    SELECT
        *,

        ROUND(
            total_payment_records * 100.0 /
            NULLIF(SUM(total_payment_records) OVER(), 0),
            2
        ) AS payment_record_percentage,

        ROUND(
            total_payment_value * 100.0 /
            NULLIF(SUM(total_payment_value) OVER(), 0),
            2
        ) AS payment_value_percentage,

        DENSE_RANK() OVER(
            ORDER BY total_payment_value DESC
        ) AS payment_revenue_rank,

        DENSE_RANK() OVER(
            ORDER BY average_payment_value DESC
        ) AS average_payment_rank

    FROM payment_method_summary
),

instalment_summary AS
(
    SELECT
        payment_type,
        payment_installments,

        COUNT(*) AS instalment_payment_records,

        COUNT(DISTINCT order_id) AS instalment_orders,

        SUM(payment_value) AS instalment_total_value,

        ROUND(
            AVG(payment_value)::numeric, 2
        ) AS instalment_average_value

    FROM delivered_payments

    GROUP BY
        payment_type,
        payment_installments
),

instalment_analysis AS
(
    SELECT
        *,

        ROUND(
            instalment_total_value * 100.0 /
            NULLIF(
                SUM(instalment_total_value) OVER(
                    PARTITION BY payment_type
                ), 0
            ),
            2
        ) AS instalment_value_percentage,

        DENSE_RANK() OVER(
            PARTITION BY payment_type
            ORDER BY instalment_total_value DESC
        ) AS instalment_value_rank

    FROM instalment_summary
)

SELECT
    pm.payment_type,

    pm.total_payment_records,
    pm.total_orders,
    pm.total_payment_value,
    pm.average_payment_value,

    pm.payment_record_percentage,
    pm.payment_value_percentage,

    pm.average_installments,
    pm.maximum_installments,

    pm.payment_revenue_rank,
    pm.average_payment_rank,

    ia.payment_installments,
    ia.instalment_payment_records,
    ia.instalment_orders,
    ia.instalment_total_value,
    ia.instalment_average_value,
    ia.instalment_value_percentage,
    ia.instalment_value_rank

FROM payment_method_analysis AS pm

JOIN instalment_analysis AS ia
    ON pm.payment_type = ia.payment_type;




   