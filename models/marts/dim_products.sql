WITH products AS (

    SELECT * FROM {{ ref('int_products') }}

),

final AS (

    SELECT
        products.product_pk,
        products.product_name,
        products.product_line,
        products.product_scale,
        products.product_vendor,
        products.product_description
    FROM products

)

SELECT * FROM final
