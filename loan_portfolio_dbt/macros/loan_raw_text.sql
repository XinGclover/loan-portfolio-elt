{% macro loan_raw_text(column) -%}
    nullif(nullif(ltrim(rtrim([{{ column }}])), ''), 'NULL')
{%- endmacro %}
