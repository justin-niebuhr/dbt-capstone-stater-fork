WITH source AS (

    SELECT * FROM {{ source('classic_models', 'products') }}

),

renamed AS (

    SELECT
        product_code,
        product_name,
        product_line,
        product_scale,
        product_vendor,
        product_description,
        quantity_in_stock,
        buy_price::FLOAT AS buy_price,
        msrp::FLOAT AS msrp,
        text_description
    FROM source

)

SELECT * FROM renamed
