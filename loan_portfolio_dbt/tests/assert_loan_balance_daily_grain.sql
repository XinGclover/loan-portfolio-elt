select count_big(*) as duplicate_rows
from {{ ref('stg_loan_balance') }}
group by source_id, loan_account_id, balance_date
having count_big(*) > 1
