create index idx_acconts_customer_id
on accounts (customer_id);

create index idx_operations_account_id_created_at
on operations (account_id,created_at desc);

create index idx_transfers_by_from_account_id_completed_at
on transfers(from_account_id, completed_at);

create index idx_accounts_status_balance
on accounts(balance desc)
where status='COMPLETED';
select * from account_status_history ash ;

create index idx_accounts_status_history_account_id
on account_status_history(account_id,changed_at desc);

