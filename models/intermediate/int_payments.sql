WITH payments AS (

    SELECT * FROM {{ ref('stg_classic_models__payments') }}

),

customers AS (

    SELECT * FROM {{ ref('int_customers') }}

),

joined AS (

    SELECT
        customers.customer_pk,
        payments.customer_number,
        payments.check_number,
        payments.payment_date,
        payments.amount
    FROM payments
    INNER JOIN customers
        ON payments.customer_number = customers.customer_number

)

SELECT * FROM joined
