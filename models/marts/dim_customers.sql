WITH customers AS (

    SELECT * FROM {{ ref('int_customers') }}

),

final AS (

    SELECT
        customers.customer_pk,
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
