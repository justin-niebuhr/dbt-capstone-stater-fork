WITH date_spine AS (

    SELECT * FROM {{ ref('stg_date_spine') }}

),

final AS (

    SELECT
        date_spine.date_day,
        EXTRACT(YEAR FROM date_spine.date_day)::NUMBER(4, 0) AS date_year,
        EXTRACT(QUARTER FROM date_spine.date_day)::NUMBER(2, 0) AS date_quarter,
        EXTRACT(MONTH FROM date_spine.date_day)::NUMBER(2, 0) AS date_month,
        EXTRACT(WEEK FROM date_spine.date_day)::NUMBER(2, 0) AS date_week,
        EXTRACT(DAY FROM date_spine.date_day)::NUMBER(2, 0) AS date_day_of_month
    FROM date_spine

)

SELECT * FROM final
