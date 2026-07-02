WITH order_details AS (

    SELECT * FROM {{ ref('int_order_details') }}

),

final AS (

    SELECT
        order_details.order_pk,
        order_details.product_pk,
        order_details.customer_pk,
        order_details.order_line_number,
        order_details.product_code,
        order_details.quantity_ordered,
        order_details.price_each,
        order_details.order_date
    FROM order_details

)

SELECT * FROM final
