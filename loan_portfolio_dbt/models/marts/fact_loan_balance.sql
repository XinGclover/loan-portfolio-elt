-- Keep one row per source balance snapshot record.
-- Link each balance record to the current account version at build time.
-- Aggregate balances across accounts for a single reporting date.
with balances as (
    select
        source_id,
        loan_account_balance_id,
        loan_account_id,
        balance_date_id,
        account_currency_id,
        balance_sek
    from {{ ref('stg_loan_balance') }}
),

current_accounts as (
    select
        source_id,
        loan_account_id,
        loan_account_key
    from {{ ref('dim_loan_account') }}
    where is_current = 1
)

select
    b.source_id,
    b.loan_account_balance_id,
    b.loan_account_id,
    a.loan_account_key,
    b.balance_date_id as balance_date_key,
    b.account_currency_id,
    b.balance_sek
from balances as b
-- Keep the original balance grain and resolve the account dimension key.
left join current_accounts as a
    on b.source_id = a.source_id
    and b.loan_account_id = a.loan_account_id