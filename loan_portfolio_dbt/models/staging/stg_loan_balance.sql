select
    {{ loan_raw_text('LoanAccountBalanceId') }} as loan_account_balance_id,
    {{ loan_raw_text('SourceId') }} as source_id,
    try_convert(int, {{ loan_raw_text('BalanceDateId') }}) as balance_date_id,
    try_convert(date, {{ loan_raw_text('BalanceDateId') }}, 112) as balance_date,
    {{ loan_raw_text('LoanAccountId') }} as loan_account_id,
    {{ loan_raw_text('ProductId') }} as product_id,
    {{ loan_raw_text('AccountCurrencyId') }} as account_currency_id,
    {{ loan_raw_text('AccountStatusId') }} as account_status_id,
    try_convert(int, {{ loan_raw_text('NumOfTransactions') }}) as num_of_transactions,
    {{ loan_raw_decimal('NetTransactionAmount') }} as net_transaction_amount,
    {{ loan_raw_decimal('NetTransactionAmountSek') }} as net_transaction_amount_sek,
    {{ loan_raw_decimal('AccruedInterest') }} as accrued_interest,
    {{ loan_raw_decimal('AccruedInterestSEK') }} as accrued_interest_sek,
    {{ loan_raw_decimal('Balance') }} as balance,
    {{ loan_raw_decimal('BalanceSek') }} as balance_sek,
    {{ loan_raw_decimal('LTV') }} as ltv,
    {{ loan_raw_text('PrecedingId') }} as preceding_id
from {{ source('raw', 'loan_balance') }}
