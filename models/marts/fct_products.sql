WITH products AS (

    SELECT * FROM {{ ref('int_products') }}

),

final AS (

    SELECT
        products.product_pk,
        products.quantity_in_stock,
        products.buy_price,
        products.msrp,
        CURRENT_DATE() AS snapshot_date
    FROM products

)

SELECT * FROM final
