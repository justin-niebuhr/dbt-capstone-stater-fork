WITH orders AS (

    SELECT * FROM {{ ref('int_orders') }}

),

final AS (

    SELECT
        orders.order_pk,
        orders.required_date,
        orders.shipped_date,
        orders.status,
        orders.comments
    FROM orders

)

SELECT * FROM final
