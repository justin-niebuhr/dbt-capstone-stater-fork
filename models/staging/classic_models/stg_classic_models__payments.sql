WITH source AS (

    SELECT * FROM {{ source('classic_models', 'payments') }}

),

renamed AS (

    SELECT
        customer_number,
        check_number,
        payment_date,
        amount::FLOAT AS amount
    FROM source

)

SELECT * FROM renamed
