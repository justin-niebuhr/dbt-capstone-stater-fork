WITH orders AS (

    SELECT * FROM {{ ref('stg_classic_models__orders') }}

),

final AS (

    SELECT
        {{ generate_binary_surrogate_key(['orders.order_number']) }} AS order_pk,
        orders.order_number,
        orders.required_date,
        orders.shipped_date,
        orders.status,
        orders.comments
    FROM orders

)

SELECT * FROM final
