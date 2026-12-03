-- Keep one row per source transaction record for transaction counts and SEK totals.
-- Link each transaction to the current account version at build time.
-- Preserve transactions with no account match so they can be detected by data tests.

with transactions as (
    select
        source_id,
        loan_account_transaction_id,
        loan_account_id,
        transaction_date_id,
        transaction_status,
        transaction_amount_sek
    from {{ ref('stg_loan_transaction') }}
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
    t.source_id,
    t.loan_account_transaction_id,
    t.loan_account_id,
    a.loan_account_key,
    t.transaction_date_id as transaction_date_key,
    t.transaction_status,
    t.transaction_amount_sek
from transactions as t
-- Keep the source transaction even if its account has no dimension match.
left join current_accounts as a
    on t.source_id = a.source_id
    and t.loan_account_id = a.loan_account_id