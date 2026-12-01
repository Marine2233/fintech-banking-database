
select balance,a.account_number  from accounts a
where a.balance > a.daily_transfer_limit
order by a.account_number ;

select o.balance_after,o.description   from operations o
where o.balance_after = 0.00;


select t.amount ,t.from_account_id ,t.to_account_id ,t.created_at ,t.status  from transfers t
where t.status = 'COMPLETED' and( t.amount between 10000 and 50000)
order by t.created_at ;


select t.amount ,t.status, t.created_at ,t.failure_reason   from transfers t
where t.status ilike'failed'
order by t.created_at ;


--Финансовые операции за февраль 2026 года.
--DEPOSIT и TRANSFER_IN за указанный период (зафиксировать границы в
--комментарии).
select o.operation_id ,o.operation_type ,o.created_at  from operations o
where o.operation_type in('DEPOSIT','TRABSFER_IN')
and (o.created_at >= '2026-02-01 00:00:00+3' and o.created_at < '2026-03-1 00:00:00+3')
order by o.created_at ;

select o.operation_id ,o.operation_type ,o.created_at  from operations o
where o.created_at >= '2026-01-01 00:00:00+3' and o.created_at < '2027-01-01 00:00:00+3'
order by o.created_at ;

select distinct a.customer_id from accounts a
where a.status ilike'active'
order by a.customer_id ;

select * from accounts a
order by balance desc, a.account_id
limit 5;
select * from accounts a
order by balance desc,a.account_id
offset 5
limit 5;
select * from accounts a
order by balance desc,a.account_id
offset 10
limit 5;

select a.account_number, a.status ,a.balance  from accounts a
order by a.balance desc
limit 5;

select a.account_id , a.status ,a.balance   from accounts a
where a.status in('ACTIVE', 'BLOCKED') and (a.balance < 5000 or a.balance > 30000)
order by a.account_id  ;

select a.balance   from accounts a
where a.account_type  ilike'saving' and a.balance > 50000;

select a.balance   from accounts a
where a.status ilike'active' and a.balance between 10000 and 100000;

select c.full_name  from customers c
where c.full_name ilike'%а%' or c.full_name ilike'%о%';

select c.phone  , c.full_name  from customers c
where c.phone is null or length(btrim(c.phone )) = 0;

select c.status , c.full_name  from customers c
where c.registered_at >= '2026-01-01 00:00:00+3'
and c.registered_at <'2027-01-01 00:00:00+3'
and c.status ilike'active';