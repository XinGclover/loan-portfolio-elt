-- Keep one row per observed loan account version for historical analysis.
-- The business key identifies the account across versions.
-- The dimension key identifies a single version, and is_current marks the open version.

with account_versions as (
    select
        dbt_scd_id,
        source_id,
        loan_account_id,
        product_id,
        product,
        account_currency,
        open_date,
        cancelled_date,
        dbt_valid_from,
        dbt_valid_to
    from {{ ref('snap_loan_account') }}
)

select
    -- Each historical version gets its own key.
    dbt_scd_id as loan_account_key,
    source_id,
    loan_account_id,
    product_id,
    product,
    account_currency,
    open_date,
    cancelled_date,

    -- These timestamps describe the validity of the snapshot version.
    dbt_valid_from as valid_from,
    dbt_valid_to as valid_to,
    cast(case when dbt_valid_to is null then 1 else 0 end as bit) as is_current
from account_versions