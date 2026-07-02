{% macro generate_binary_surrogate_key(field_list) %}
    TO_BINARY(MD5({{ dbt_utils.generate_surrogate_key(field_list) }}), 'HEX')
{% endmacro %}
