create view v_customers_summary as
select c.customer_id,
c.status,
c.full_name,
c.customer_segment,
count(a.account_number)as count_acc_num,
count(a.account_number ) filter (where a.status = 'ACTIVE') as count_activ_nums,
coalesce( sum(a.balance),0.00)
from customers c
left join accounts a on a.customer_id = c.customer_id
group by c.customer_id;

select * from v_customers_summary v;

create view v_account_details as
select a.account_id,
a.account_number,
c.full_name,
coalesce(a.balance,0.00) as balance,
a.account_type,
a.status,
count(o.operation_id) as count_op,
max(o.created_at) filter(where a.account_id = o.account_id) as date_last_op from accounts a
left join customers c on a.customer_id = c.customer_id
left join operations o on a.account_id = o.account_id
group by a.account_id,c.customer_id;

select * from  v_account_details as vad;

create view v_monthly_op as
select to_char(date_trunc('MONTH',o.created_at),'MONTH YYYY-MM') as month_name ,
count(o.operation_id) as count_op ,
coalesce(sum(o.amount) filter(where o.operation_type in('DEPOSIT')),0.00) as in_deposit,
coalesce(sum(o.amount) filter(where o.operation_type in('WITHDRAWAL')),0.00) as withdrawal,
coalesce(sum(o.amount) filter(where o.operation_type in('TRANSFER_IN')),0.00) as itransfer_in,
coalesce(sum(o.amount) filter(where o.operation_type in('TRANSFER_OUT')),0.00) as transfer_out,
coalesce(sum(
case
	when o.operation_type in('DEPOSIT') then o.amount
	when o.operation_type in('WITHDRAWAL') then -o.amount
	when o.operation_type in('TRANSFER_IN') then o.amount
	when o.operation_type in('TRANSFER_OUT') then -o.amount
	else 0.00
end ),0.00)as net_change
from operations o
group by date_trunc('MONTH',o.created_at)
order by date_trunc('MONTH',o.created_at);
select * from v_monthly_op;


create materialized view v_mat_monthly_op as
select to_char(date_trunc('MONTH',o.created_at),'MONTH YYYY-MM') as month_name ,
count(o.operation_id) as count_op ,
coalesce(sum(o.amount) filter(where o.operation_type in('DEPOSIT')),0.00) as in_deposit,
coalesce(sum(o.amount) filter(where o.operation_type in('WITHDRAWAL')),0.00) as withdrawal,
coalesce(sum(o.amount) filter(where o.operation_type in('TRANSFER_IN')),0.00) as itransfer_in,
coalesce(sum(o.amount) filter(where o.operation_type in('TRANSFER_OUT')),0.00) as transfer_out,
coalesce(sum(
case
	when o.operation_type in('DEPOSIT') then o.amount
	when o.operation_type in('WITHDRAWAL') then -o.amount
	when o.operation_type in('TRANSFER_IN') then o.amount
	when o.operation_type in('TRANSFER_OUT') then -o.amount
	else 0.00
end ),0.00)as net_change
from operations o
group by date_trunc('MONTH',o.created_at)
order by date_trunc('MONTH',o.created_at);
select * from v_mat_monthly_op;

