-- Track changes to loan account attributes across successive loads.
-- Use source_id and loan_account_id together to identify the same account.
-- When a tracked attribute changes, close the previous version and store a new one.

{% snapshot snap_loan_account %}

{{
    config(
        target_schema=target.schema,
        unique_key='loan_account_business_key',
        strategy='check',
        check_cols=[
            'product_id',
            'product',
            'account_currency',
            'open_date',
            'cancelled_date'
        ]
    )
}}

select
    -- Identify the same account across successive loads.
    concat(source_id, '|', loan_account_id) as loan_account_business_key,
    source_id,
    loan_account_id,
    product_id,
    product,
    account_currency,
    open_date,
    cancelled_date
from {{ ref('stg_loan_account') }}

{% endsnapshot %}