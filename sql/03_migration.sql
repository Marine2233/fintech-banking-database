
alter table customers
add column customer_segment varchar(20) not null default 'STANDARD'
constraint check_customer_segment_type
check(customer_segment in ('STANDARD','PREMIUM','VIP'));

alter table accounts
add column daily_transfer_limit numeric(15,2) not null default 100000.00
constraint should_negative_limitable
check(daily_transfer_limit > 0);

alter table customers
alter column phone type varchar(30),
alter column phone set not null,
add constraint phone_unique unique (phone);