WITH customers AS (

    SELECT * FROM {{ ref('stg_classic_models__customers') }}

),

final AS (

    SELECT
        {{ generate_binary_surrogate_key(['customers.customer_number']) }} AS customer_pk,
        customers.customer_number,
        customers.customer_name,
        customers.customer_last_name,
        customers.customer_first_name,
        customers.sales_rep_employee_number,
        customers.credit_limit,
        customers.phone,
        customers.address_line1,
        customers.address_line2,
        customers.city,
        customers.state,
        customers.postal_code,
        customers.country
    FROM customers

)

SELECT * FROM final
