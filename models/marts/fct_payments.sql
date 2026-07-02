WITH payments AS (

    SELECT * FROM {{ ref('int_payments') }}

),

final AS (

    SELECT
        payments.customer_pk,
        payments.check_number,
        payments.payment_date,
        payments.amount
    FROM payments

)

SELECT * FROM final
