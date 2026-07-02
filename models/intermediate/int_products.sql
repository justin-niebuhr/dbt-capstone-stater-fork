WITH products AS (

    SELECT * FROM {{ ref('stg_classic_models__products') }}

),

product_lines AS (

    SELECT * FROM {{ ref('stg_classic_models__product_lines') }}

),

joined AS (

    SELECT
        products.product_code,
        products.product_name,
        products.product_line,
        products.product_scale,
        products.product_vendor,
        products.product_description,
        products.quantity_in_stock,
        products.buy_price,
        products.msrp,
        product_lines.text_description AS product_line_text_description,
        product_lines.html_description AS product_line_html_description
    FROM products
    LEFT JOIN product_lines
        ON products.product_line = product_lines.product_line
        AND products.text_description = product_lines.text_description

),

final AS (

    SELECT
        {{ generate_binary_surrogate_key(['joined.product_code']) }} AS product_pk,
        joined.product_code,
        joined.product_name,
        joined.product_line,
        joined.product_scale,
        joined.product_vendor,
        joined.product_description,
        joined.quantity_in_stock,
        joined.buy_price,
        joined.msrp
    FROM joined

)

SELECT * FROM final
