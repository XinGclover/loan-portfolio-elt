-- Multiple current versions would duplicate fact rows during the account join.
select
    source_id,
    loan_account_id
from {{ ref('dim_loan_account') }}
where is_current = 1
group by
    source_id,
    loan_account_id
having count(*) > 1