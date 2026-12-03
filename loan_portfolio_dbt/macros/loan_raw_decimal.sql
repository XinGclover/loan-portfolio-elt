{% macro loan_raw_decimal(column) -%}
    try_convert(decimal(28, 10), replace({{ loan_raw_text(column) }}, ',', '.'))
{%- endmacro %}
