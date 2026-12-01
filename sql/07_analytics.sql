select count(*) as total_customers
from customers;

select c.status, count(c.customer_id) as customers_count
from customers c
group by c.status;

select a.account_type, count(a.account_id) as accounts_count
from accounts a
group by a.account_type;

select coalesce(sum(a.balance), 0) as total_balance
from accounts a;

select round(avg(a.balance) filter (where a.status ilike 'active'), 2) as avg_active_balance
from accounts a;

select min(a.balance) as min_balance, max(a.balance) as max_balance
from accounts a;

select c.customer_id, c.full_name, count(a.account_id) as accounts_count
from customers c
left join accounts a on c.customer_id = a.customer_id
group by c.customer_id
order by c.customer_id;

select c.customer_id, c.full_name, coalesce(sum(a.balance), 0) as total_balance
from customers c
left join accounts a on a.customer_id = c.customer_id
group by c.customer_id
order by total_balance desc;

select c.customer_id, c.full_name, count(a.account_id) as accounts_count
from customers c
inner join accounts a on a.customer_id = c.customer_id
group by c.customer_id, c.full_name
having count(a.account_id) >= 2;

select c.customer_id, c.full_name, sum(a.balance) as total_balance
from customers c
inner join accounts a on a.customer_id = c.customer_id
group by c.customer_id
having sum(a.balance) > 100000
order by total_balance desc;

select o.operation_type, count(*) as operations_count, round(sum(o.amount), 2) as total_amount
from operations o
group by o.operation_type;

select to_char(date_trunc('month', o.created_at),'YYYY-MM (Month)') as month, count(*) as operations_count, round(sum(o.amount), 2) as total_amount
from operations o
group by date_trunc('month', o.created_at)
order by date_trunc('month', o.created_at);

select
    count(*) filter (where t.status ilike 'completed' ) as success_transfers,
    count(*) filter (where t.status not ilike 'completed') as failed_transfers
from transfers t;

select round(avg(t.amount), 2) as avg_success_transfer
from transfers t
where t.status ilike 'completed';

select c.customer_id, c.full_name, coalesce(sum(a.balance), 0) as total_balance
from customers c
left join accounts a on a.customer_id = c.customer_id
group by c.customer_id, c.full_name
order by total_balance desc
limit 5;

select a.account_id, a.account_number, count(o.operation_id) as operations_count
from accounts a
inner join operations o on o.account_id = a.account_id
group by a.account_id, a.account_number
order by operations_count desc
limit 5;

select c.customer_id, c.full_name,
    coalesce(sum(o.amount) filter (where o.operation_type ilike 'deposit'), 0) as total_deposit,
    coalesce(sum(o.amount) filter (where o.operation_type ilike 'withdrawal'), 0) as total_withdrawal
from customers c
left join accounts a on a.customer_id = c.customer_id
left join operations o on o.account_id = a.account_id
group by c.customer_id, c.full_name
order by c.customer_id;

select round(count(*) filter(where t.status ilike'completed') * 100.0 / count(*),2)as precent from transfers t;

