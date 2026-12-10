
begin;

insert into customers (full_name, email, phone, birth_date, status)
values ('Тестовый Клиент Переводов', 'transfer.test@example.com', '+79998887766', '1990-05-05', 'ACTIVE');

insert into accounts (customer_id, account_number, account_type, balance)
values
    ((select customer_id from customers where email = 'transfer.test@example.com'), '40817810000000009901', 'CURRENT', 0.00),
    ((select customer_id from customers where email = 'transfer.test@example.com'), '40817810000000009902', 'SAVINGS', 0.00);

update accounts
set
    balance = balance + 10000.00,
    updated_at = CURRENT_TIMESTAMP
where account_number = '40817810000000009901';

insert into operations (
    account_id,
    transfer_id,
    operation_type,
    amount,
    balance_before,
    balance_after,
    description
)
values (
    (select account_id from accounts where account_number = '40817810000000009901'),
    null,
    'DEPOSIT',
    10000.00,
    0.00,
    10000.00,
    'Пополнение счёта через банкомат'
);

insert into transfers (
    idempotency_key,
    from_account_id,
    to_account_id,
    amount,
    status,
    completed_at,
    failure_reason
)
values (
    gen_random_uuid(),
    (select account_id from accounts where account_number = '40817810000000009901'),
    (select account_id from accounts where account_number = '40817810000000009902'),
    3000.00,
    'COMPLETED',
    CURRENT_TIMESTAMP,
    null
);

update accounts
set
    balance = balance - 3000.00,
    updated_at = CURRENT_TIMESTAMP
where account_number = '40817810000000009901';

update accounts
set
    balance = balance + 3000.00,
    updated_at = CURRENT_TIMESTAMP
where account_number = '40817810000000009902';

insert into operations (
    account_id,
    transfer_id,
    operation_type,
    amount,
    balance_before,
    balance_after,
    description
)
values
    ((select account_id from accounts where account_number = '40817810000000009901'),
        (select max(transfer_id) from transfers),
        'TRANSFER_OUT',
        3000.00,
        10000.00,
        7000.00,
        'Исходящий перевод между счетами'),
    ((select account_id from accounts where account_number = '40817810000000009902'),
        (select max(transfer_id) from transfers),
        'TRANSFER_IN',
        3000.00,
        0.00,
        3000.00,
        'Входящий перевод между счетами');

select account_number, balance
from accounts
where account_number like '408178100000000099%';

select operation_type, amount, balance_before, balance_after, description
from operations
order by operation_id desc
limit 3;

rollback;

update accounts
set
updated_at = current_timestamp,
account_number = '40817810000000000100'
where account_id = 1;

--delete from customers
--where customer_id =1;

insert into customers (full_name, email, phone, birth_date, status)
values ('Тестов Тест Тестович', 'test.delete@example.com', '+79990009988', '1990-01-01', 'ACTIVE')
returning *;

delete from customers
where email = 'test.delete@example.com'
returning *;

update customers c
set
status ='ACTIVE',
deleted_at = null
where  c.status = 'DELETED' and c.deleted_at is not null
returning *;


begin ;

update customers c
set
status = 'DELETED',
deleted_at = current_timestamp
where deleted_at is null
and not exists(select 1 from accounts a
where a.customer_id = c.customer_id
and
a.status in('ACTIVE','BLOCKED'))

returning *;

commit ;

begin ;
update accounts
set status = 'CLOSED',
closed_at = current_timestamp,
updated_at = current_timestamp
where account_id = 2
  and balance = 0
  and status != 'CLOSED'
returning *;

insert into account_status_history (account_id,
	old_status ,
	new_status ,
	changed_at ,
	reason)
	values (
    2,
    'ACTIVE',
    'CLOSED',
    current_timestamp ,
    'Закрытие счёта по инициативе клиента');
	commit ;
	rollback ;

select * from account_status_history;

begin;

	update accounts
	set
	status = 'ACTIVE',
	updated_at = current_timestamp
	where customer_id = 1 and account_number = '40817810000000000101'
	returning *;

	insert into account_status_history (account_id,
	old_status ,
	new_status ,
	changed_at ,
	reason)
	values (1,'BLOCKED','ACTIVE',current_timestamp ,'ROLLBACK STATE')
	returning *;

	commit;


begin;

update accounts
set
status = 'BLOCKED',
updated_at = current_timestamp
where customer_id = 1 and account_number = '40817810000000000101'
returning *;

insert into account_status_history (account_id,
old_status ,
new_status ,
changed_at ,
reason)
values (1,'ACTIVE','BLOCKED',current_timestamp ,'brocken operation')
returning *;

commit;

rollback ;

insert into customers (full_name, email, phone, birth_date, status)
values ('Иванов Иван Иванович', 'ivanov.ivan@example.ru', '+79990001122', '1992-05-14', 'ACTIVE')
on conflict (email) do update
set
full_name = 'conflict',
phone = '+79990001121'
returning *;


update customers
set customer_segment = 'PREMIUM'
where customer_id = 1
returning full_name, customer_segment;


select * from customers
where customer_id = (select customer_id from customers c where c.full_name = 'Иванов Иван Иванович');

update customers
set
phone = '+79991234566',
email = 'ivanov.ivan@example.ru'
where customer_id = 1
returning *;

select * from accounts
where customer_id = (select customer_id from customers c where c.full_name = 'Иванов Иван Иванович');

insert into accounts (customer_id, account_number, account_type)
values
(1, '40817810000000000101', 'CURRENT'),
(1, '40817810000000000102', 'SAVINGS')
returning *;

insert into customers (
    full_name,
    email,
    phone,
    birth_date,
    registered_at,
    status,
    customer_segment,
    deleted_at
)
values
    ('Смирнова Анна Сергеевна', 'smirnova.anna@example.com', '+79991234568', '1995-08-21', CURRENT_TIMESTAMP, 'ACTIVE', 'PREMIUM', NULL),
    ('Петров Алексей Дмитриевич', 'petrov.alex@example.com', '+79991234569', '1988-11-03', CURRENT_TIMESTAMP, 'ACTIVE', 'VIP', NULL),
    ('Козлова Елена Викторовна', 'kozlova.elena@example.com', '+79991234570', '2000-02-17', CURRENT_TIMESTAMP, 'ACTIVE', 'STANDARD', NULL)
returning *;


insert into customers(
full_name ,
email,
phone,
birth_date,
registered_at,
status,
deleted_at)
values ('Иванов Иван Иванович',
    'ivanov.ivan@example.com',
    '+79991234567',
    '1992-05-14',
    CURRENT_TIMESTAMP,
    'ACTIVE',
    NULL)
returning *;