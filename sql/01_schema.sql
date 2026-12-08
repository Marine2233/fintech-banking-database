create table customers(
customer_id bigint primary key generated always as identity,
full_name VARCHAR(150) not null,
email VARCHAR(150) not null unique,
phone VARCHAR(20) unique,
birth_date DATE not null,
registered_at TIMESTAMPTZ not null default CURRENT_TIMESTAMP,
status VARCHAR(20) not null default 'ACTIVE',

deleted_at TIMESTAMPTZ,

constraint check_fullName_not_blank
check(length(btrim(full_name ))> 0),

constraint check_customer_status
check(status in('ACTIVE','BLOCKED','DELETED')),

constraint check_status_deleted
check((status = 'DELETED' and deleted_at is not null) or
	(status != 'DELETED' and deleted_at is null))
);

create table accounts(
account_id bigint primary key generated always as identity,
customer_id bigint not null references customers(customer_id) on delete restrict,
account_number VARCHAR(20) not null unique ,
account_type VARCHAR(20) not null ,
balance NUMERIC(15,2) not null default 0.00,
currency char(3) not null default 'RUB',
status VARCHAR(20) not null default 'ACTIVE',
opened_at TIMESTAMPTZ not null default CURRENT_TIMESTAMP,
closed_at TIMESTAMPTZ ,
updated_at TIMESTAMPTZ not null default CURRENT_TIMESTAMP,

constraint check_balance_is_not_null_and_not_negative
check(balance is not null and balance >= 0),

constraint check_currency_only_RUB
check(currency = 'RUB'),

constraint check_status_type
check(status in('ACTIVE','BLOCKED','CLOSED')),

constraint check_account_type
check(account_type in ('CURRENT', 'SAVINGS', 'DEPOSIT')),

constraint check_closed_accountNum_equal_balance_zero
check(
(status = 'CLOSED' and balance = 0 and closed_at is not null) or
(status != 'CLOSED' and closed_at is null)),

constraint check_closed_at_consistency
check(closed_at is null or closed_at >= opened_at)
);


create table transfers(
transfer_id bigint primary key generated always as identity,
idempotency_key UUID unique not null,
from_account_id bigint references accounts(account_id) not null,
to_account_id bigint references accounts(account_id) not null,
amount NUMERIC(15,2) not null,
status VARCHAR(20) not null,
created_at TIMESTAMPTZ not null default current_timestamp,
completed_at TIMESTAMPTZ,
failure_reason TEXT ,

constraint check_status
check(status in('PENDING', 'COMPLETED', 'FAILED')),

constraint check_amount_positive_and_numAccount_not_equals
check(amount > 0 and from_account_id != to_account_id),

constraint check_valid_complitedAt_for_status
check((status = 'PENDING' and completed_at is  null and failure_reason is null) or
(status = 'COMPLETED' and completed_at is not null and failure_reason is null) or
(status = 'FAILED' and completed_at is not null and length(btrim(failure_reason))> 0 and failure_reason is not null)),

constraint check_completed_after_created
check (completed_at is null or completed_at >= created_at)
);

create table operations(
operation_id bigint primary key generated always as identity,
account_id bigint references accounts (account_id) not null,
transfer_id bigint references transfers(transfer_id),
operation_type VARCHAR(20) not null,
amount NUMERIC(15,2) not null,
balance_before NUMERIC(15,2) not null,
balance_after NUMERIC(15,2)not null,
created_at TIMESTAMPTZ not null default current_timestamp,
description TEXT,

constraint check_operationType
check(operation_type in ('DEPOSIT','WITHDRAWAL','TRANSFER_IN','TRANSFER_OUT')),

constraint check_amount_is_positive
check((amount > 0 )and
(balance_before >= 0) and
(balance_after >= 0)),

constraint check_balance_for_Operation_type
check((operation_type = 'DEPOSIT' or operation_type = 'TRANSFER_IN') and balance_after = balance_before + amount or
(operation_type = 'WITHDRAWAL' or operation_type = 'TRANSFER_OUT') and balance_after = balance_before - amount),



constraint check_id_TRANSFER_IN_and_TRANSFER_OUT
check((operation_type in ('TRANSFER_IN','TRANSFER_OUT')) and transfer_id is not null or
((operation_type not in('TRANSFER_IN','TRANSFER_OUT')) and transfer_id is  null)),

constraint uq_operations_transfer_type
unique(transfer_id,operation_type)
);

create table account_status_history(
history_id bigint primary key generated always as identity,
account_id bigint references accounts(account_id)not null,
old_status varchar(20)not null,
new_status varchar(20)not null,
changed_at timestamptz not null default current_timestamp,
reason text not null,

constraint check_valid_status
check((old_status in('ACTIVE','BLOCKED','CLOSED')) and
(new_status in('ACTIVE','BLOCKED','CLOSED')) and
(old_status != new_status )),

constraint check_reason_not_blank
check(length(btrim(reason)) > 0)
);