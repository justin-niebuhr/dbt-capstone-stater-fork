WITH source AS (

    SELECT * FROM {{ source('classic_models', 'order_details') }}

),

renamed AS (

    SELECT
        order_number,
        product_code,
        order_line_number,
        quantity_ordered,
        price_each::FLOAT AS price_each
    FROM source

)

SELECT * FROM renamed
