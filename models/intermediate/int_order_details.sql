WITH order_details AS (

    SELECT * FROM {{ ref('stg_classic_models__order_details') }}

),

orders AS (

    SELECT * FROM {{ ref('stg_classic_models__orders') }}

),

customers AS (

    SELECT * FROM {{ ref('int_customers') }}

),

products AS (

    SELECT * FROM {{ ref('int_products') }}

),

joined AS (

    SELECT
        {{ generate_binary_surrogate_key(['order_details.order_number']) }} AS order_pk,
        products.product_pk,
        customers.customer_pk,
        order_details.order_number,
        order_details.product_code,
        order_details.order_line_number,
        order_details.quantity_ordered,
        order_details.price_each,
        orders.order_date
    FROM order_details
    INNER JOIN orders
        ON order_details.order_number = orders.order_number
    INNER JOIN customers
        ON orders.customer_number = customers.customer_number
    INNER JOIN products
        ON order_details.product_code = products.product_code

)

SELECT * FROM joined
