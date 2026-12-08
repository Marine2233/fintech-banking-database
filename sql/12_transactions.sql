--test data
insert into customers (full_name, email, phone, birth_date)
values ('TEST_CLIENT', 'test@mail.ru', '+79990000001', '1990-01-01');
insert into accounts (customer_id, account_number, account_type, balance, status)
values
    ((select customer_id from customers where email = 'test@mail.ru'), 'TEST_ACC_001', 'CURRENT', 50000.00, 'ACTIVE'),
    ((select customer_id from customers where email = 'test@mail.ru'), 'TEST_ACC_002', 'SAVINGS', 10000.00, 'ACTIVE');
select account_id, customer_id, account_number, balance, status
from accounts
where account_number like 'TEST_%';

--

rollback;

begin;
select
    a.account_id,
    a.account_number,
    a.balance,
    c.customer_id,
    c.full_name
from accounts a
join customers c on a.customer_id = c.customer_id
where a.status = 'ACTIVE'
  and c.status = 'ACTIVE'
  and c.full_name ='TEST_CLIENT'
order by a.account_id ;

select a.account_id ,a.balance from accounts a
where a.account_number = 'TEST_ACC_001' and a.status ='ACTIVE'
for update;

update accounts
set balance = balance +5000.00,
 updated_at = current_timestamp
where account_number = 'TEST_ACC_001'  and status ='ACTIVE'
returning account_id,balance;
savepoint step_update;

insert into operations (
    account_id,
    transfer_id,
    operation_type,
    amount,
    balance_before,
    balance_after,
    description
)values (
    (select account_id from accounts where account_number = 'TEST_ACC_001'),
    null,
    'DEPOSIT',
    5000.00,
    50000.00,
    55000.00,
    'пополнение счёта на 5000 рублей'
);
savepoint insert_val_in_op;

select a.balance = o.balance_after as is_balance_equals,
o.balance_after = o.balance_before + o.amount as is_summ_valid
from accounts a
join operations o on a.account_id =o.account_id
where a.account_number  = 'TEST_ACC_001';
commit;

--3000

begin;
select c.full_name,a.account_number ,a.balance from accounts a
join customers c on a.customer_id = c.customer_id
where c.status = 'ACTIVE' and A.status = 'ACTIVE' and c.full_name ='TEST_CLIENT' and a.account_number = 'TEST_ACC_001'
for update;

update accounts a
set balance = a.balance - 3000.00,
updated_at = current_timestamp
where a.account_number = 'TEST_ACC_001' and balance >= 3000.00
returning a.account_number ,a.balance ;

insert into operations (
    account_id,
    transfer_id,
    operation_type,
    amount,
    balance_before,
    balance_after,
    description
)values ((select a.account_id  from accounts a where a.account_number = 'TEST_ACC_001'),
null,
'WITHDRAWAL',
3000.00,
55000.00,
52000.00,
'сняти в банкомате.'
);

select c.full_name,a.account_number ,a.balance, o.amount ,o.balance_after ,o.balance_before  from accounts a
join customers c on c.customer_id = a.customer_id
join operations o on a.account_id = o.account_id
where a.account_number = 'TEST_ACC_001';
commit;

--test

begin;

select a.account_id, a.account_number, a.balance
from accounts a
join customers c on a.customer_id = c.customer_id
where c.status = 'ACTIVE'
  and a.status = 'ACTIVE'
  and a.account_number = 'TEST_ACC_001'
for update ;

update accounts a
set balance = a.balance - 999999.00,
    updated_at = current_timestamp
where a.account_number = 'TEST_ACC_001'
  and a.balance >= 999999.00
returning a.account_number, a.balance;

rollback;

select a.account_number, a.balance, count(o.operation_id) as ops_count
from accounts a
left join operations o on o.account_id = a.account_id
where a.account_number = 'TEST_ACC_001'
group by a.account_id;

--transfer 10000 рублей
Перед выполнением проверить: оба счёта существуют и различаются; оба владельца и
счёта активны; сумма положительна; средств достаточно; дневной лимит исходящих
успешных переводов не превышен; ключ идемпотентности не использован.
Дневной лимит определяется по UTC-дате completed_at успешных исходящих переводов
отправителя.
select gen_random_uuid();
begin ;

select count(*)from transfers t
where t.idempotency_key = '9ed21166-a827-4a7c-af0f-5065a4eae2d6';

insert into transfers (idempotency_key, from_account_id, to_account_id, amount, status)
values (
    '9ed21166-a827-4a7c-af0f-5065a4eae2d6',
    (select account_id from accounts where account_number = 'TEST_ACC_001'),
    (select account_id from accounts where account_number = 'TEST_ACC_002'),
    10000.00,
    'PENDING'
)
returning transfer_id;

select c.full_name ,a.account_number,a.balance ,a.daily_transfer_limit from accounts a
join customers c on c.customer_id = a.customer_id
where a.account_number in('TEST_ACC_001','TEST_ACC_002')
and 'TEST_ACC_001' != 'TEST_ACC_002'
and a.status  = 'ACTIVE'
and c.status = 'ACTIVE'
order by a.account_id
for update;

select  a.daily_transfer_limit - coalesce(sum(t.amount),0.00) >= 10000.00 as limit_is_ok ,
a.balance >= 10000.00 as balance_is_ok from accounts a
left join transfers t on t.to_account_id  = a.account_id and t.status = 'COMPLETED'and (t.completed_at at time zone 'UTC')::date = (current_date at time zone 'UTC')::date
where a.account_number = 'TEST_ACC_001'
group by a.account_id;

update accounts a
set balance = a.balance - 10000.00,
updated_at = current_timestamp
where a.account_number = 'TEST_ACC_001' and a.balance >= 10000.00 and a.daily_transfer_limit >= 10000.00
returning account_number,balance;

update accounts a2
set balance = a2.balance + 10000.00,
updated_at = current_timestamp
where a2.account_number = 'TEST_ACC_002'
returning account_number,balance;

insert into operations (account_id, transfer_id, operation_type, amount, balance_before, balance_after, description)
values (
    (select account_id from accounts where account_number = 'TEST_ACC_001'),
    (select transfer_id from transfers where idempotency_key = '9ed21166-a827-4a7c-af0f-5065a4eae2d6' ),
    'TRANSFER_OUT',
    10000.00,
    52000,
    42000.00,
    'исходящий перевод -10000 руб.'
);

insert into operations (account_id, transfer_id, operation_type, amount, balance_before, balance_after, description)
values (
    (select account_id from accounts where account_number = 'TEST_ACC_002'),
    (select transfer_id from transfers where idempotency_key = '9ed21166-a827-4a7c-af0f-5065a4eae2d6' ),
    'TRANSFER_IN',
    10000.00,
    7000.00,
    17000.00,
    'входящий перевод +10000 руб.'
);

update transfers t
set status ='COMPLETED',
completed_at = current_timestamp
where t.idempotency_key = '9ed21166-a827-4a7c-af0f-5065a4eae2d6' and status = 'PENDING'
returning transfer_id , status;

select
    o.operation_type,
    a.balance = o.balance_after as is_balance_matched,
    o.balance_after = o.balance_before + (case when o.operation_type = 'TRANSFER_IN' then o.amount else -o.amount end) as is_math_valid
from operations o
join accounts a on a.account_id = o.account_id
join transfers t on t.transfer_id = o.transfer_id
where t.idempotency_key = '9ed21166-a827-4a7c-af0f-5065a4eae2d6';

commit;


select c.full_name , a.account_id,a.account_number,c.status ,a.status,a.balance  from accounts a
join customers c on c.customer_id  = a.account_id  where c.email ='test@mail.ru';

begin ;

update accounts a
set STATUS = 'BLOCKED'
where a.account_id = 19 and a.account_number = '40817810000000000019';

insert into transfers (idempotency_key, from_account_id, to_account_id, amount, status)
values (
    '55555555-5555-5555-5555-555555555501',
    (select account_id from accounts where account_number = 'TEST_ACC_001'),
    (select account_id from accounts where account_number = '40817810000000000019'),
    10000,
    'PENDING'
);

savepoint idempotency;

select a.account_id ,a.balance ,a.status from accounts a
where a.account_number in('TEST_ACC_001','40817810000000000019')
order by a.account_id
for update;

rollback to idempotency;

update transfers
set status = 'FAILED',
    completed_at = current_timestamp,
    failure_reason = 'Владелец счёта заблокирован (status = BLOCKED)'
where idempotency_key = '55555555-5555-5555-5555-555555555501'
returning transfer_id, status, failure_reason;

commit;


update accounts a
set STATUS = 'ACTIVE'
where a.account_id = 19 and a.account_number = '40817810000000000019';

begin;
insert into transfers (idempotency_key, from_account_id, to_account_id, amount, status)
values (
    '55555555-5555-5555-5555-555555555501',
    (select account_id from accounts where account_number = 'TEST_ACC_001'),
    (select account_id from accounts where account_number = 'TEST_ACC_001'),
    1000.00,
    'PENDING'
);
rollback;

begin;
select transfer_id, idempotency_key, from_account_id, to_account_id, amount, status, completed_at
from transfers
where idempotency_key = '55555555-5555-5555-5555-555555555501';
commit;

select transfer_id, idempotency_key, amount, status, failure_reason
from transfers
where idempotency_key::text like '55555555-%';

select count(*) as operations_for_failed_transfers
from operations o
join transfers t on t.transfer_id = o.transfer_id
where t.idempotency_key::text like '55555555-%';

commit;

begin;
select transfer_id, from_account_id, to_account_id, amount, status
from transfers
where idempotency_key = '77777777-7777-7777-7777-777777777777';

insert into transfers (idempotency_key, from_account_id, to_account_id, amount, status)
values (
    '77777777-7777-7777-7777-777777777777',
    (select account_id from accounts where account_number = 'TEST_ACC_001'),
    (select account_id from accounts where account_number = 'TEST_ACC_002'),
    1000.00,
    'PENDING'
)
returning transfer_id;
savepoint create_pending;

select account_id, account_number, balance
from accounts
where account_number in ('TEST_ACC_001', 'TEST_ACC_002')
order by account_id
for update;

update accounts
set balance = balance - 1000.00, updated_at = current_timestamp
where account_number = 'TEST_ACC_001' and balance >= 1000.00
returning account_id, balance;

update accounts
set balance = balance + 1000.00, updated_at = current_timestamp
where account_number = 'TEST_ACC_002'
returning account_id, balance;


insert into operations (account_id, transfer_id, operation_type, amount, balance_before, balance_after, description)
values
(
    (select account_id from accounts where account_number = 'TEST_ACC_001'),
    (select transfer_id from transfers where idempotency_key = '77777777-7777-7777-7777-777777777777'),
    'TRANSFER_OUT',
    1000.00,
    42000.00,
    41000.00,
    'перевод по ключу 77777777'
),
(
    (select account_id from accounts where account_number = 'TEST_ACC_002'),
    (select transfer_id from transfers where idempotency_key = '77777777-7777-7777-7777-777777777777'),
    'TRANSFER_IN',
    1000.00,
    17000.00,
    18000.00,
    'перевод по ключу 77777777'
);

update transfers
set status = 'COMPLETED', completed_at = current_timestamp
where idempotency_key = '77777777-7777-7777-7777-777777777777';
commit;

begin;
select transfer_id,status
from transfers
where idempotency_key = '77777777-7777-7777-7777-777777777777';
commit;

select count(transfer_id ) as transfers_count
from transfers
where idempotency_key = '77777777-7777-7777-7777-777777777777';

select count(*) as operations_count
from operations o
join transfers t on t.transfer_id = o.transfer_id
where t.idempotency_key = '77777777-7777-7777-7777-777777777777';
