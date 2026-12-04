select a.account_number, a.balance  from accounts a
where a.balance >(select avg(a2.balance ) from accounts a2
where a.customer_id  = a2.customer_id  );

select full_name from customers c
where not exists(select 1 from accounts a
join transfers t on t.to_account_id = a.account_id or t.from_account_id = a.account_id
where a.customer_id = a.customer_id
and t.status = 'COMLETED'
);

select a.account_number  from accounts a
where not exists(select  1 from operations o
where a.account_id = o.account_id )
order by a.account_number ;

select c.full_name  from customers c
where not exists(select 1 from accounts a
where c.customer_id  = a.customer_id);

select c.full_name  from customers c
where exists(select 1 from accounts a
where a.customer_id = c.customer_id and a.balance > 5000);

select a.account_number , a.balance  from accounts a
where a.balance > (select avg(a2.balance)  from accounts a2 )
order by balance desc;

select a.account_number as acc_from ,a2.account_number as acc_to , t.amount ,
case
	when t.status ='COMPLETED' then 'ИСПОЛНЕН'
	when t.status = 'PENDING' then 'В ПРОЦЕССЕ'
	when t.status = 'FAILED' then 'ПРЕРВАННЫЙ'
end	as status_type
from transfers t
left join accounts a on a.account_id = t.from_account_id
left join accounts a2 on a2.account_id =t.to_account_id
order by t.status,t.transfer_id  ;

select a.account_id ,c.full_name ,coalesce(sum(a.balance),0.00)  from accounts a
right join customers c on a.customer_id  = c.customer_id
group by a.account_id,c.full_name
order by coalesce(sum(a.balance),0.00) desc;

select c.full_name ,coalesce(c.phone,'не указан') from customers c ;

select a.account_number ,a.balance ,
case
when a.balance = 0 then 'EMPTY'
when a.balance > 0 and a.balance < 10000 then 'LOW'
when a.balance >= 10000 and a.balance < 100000 then 'MEDIUM'
when a.balance > 100000 then 'HIGH'
end as type_account_nums
from accounts a ;

select a.customer_id   from accounts a
where exists(select 1 from customers c where a.customer_id  = c.customer_id )
and exists(select 1 from transfers t where a.account_id  = t.from_account_id  and status = 'COMPLETED')
union all
select a2.customer_id  from accounts a2
where exists(select 1 from customers c where a2.customer_id  = c.customer_id )
and exists(select 1 from transfers t where a2.account_id  =t.to_account_id and status ='COMPLETED');

select a.customer_id   from accounts a
where exists(select 1 from customers c where a.customer_id  = c.customer_id )
and exists(select 1 from transfers t where a.account_id  = t.from_account_id  and status = 'COMPLETED')
union
select a2.customer_id  from accounts a2
where exists(select 1 from customers c where a2.customer_id  = c.customer_id )
and exists(select 1 from transfers t where a2.account_id  =t.to_account_id and status ='COMPLETED');

cte

with report_count_operation as(
select to_char(date_trunc('month',o.created_at ),'MONTH YYYY-MM') as month_name,count(*) as count_op from operations o
group by date_trunc('month',o.created_at )),
summ_operation as(
select to_char(date_trunc('month',o.created_at ),'MONTH YYYY-MM') as month_name ,coalesce(sum(o.amount ),0.00)as summ_op from operations o
where o.operation_type in('TRANSFER_IN','DEPOSIT')
group by date_trunc('month',o.created_at )),
summ_withdrawl as (select to_char(date_trunc('month', o.created_at), 'MONTH YYYY-MM') as month_name,coalesce(sum(o.amount), 0.00) as sum_withdrawal
from operations o
where o.operation_type in ('WITHDRAWAL', 'TRANSFER_OUT')
group by date_trunc('month', o.created_at))
select r.month_name  ,r.count_op ,s.summ_op ,coalesce( w.sum_withdrawal,0.00) ,
coalesce(s.summ_op, 0.00) - coalesce(w.sum_withdrawal , 0.00) AS net_change from report_count_operation r
left join summ_operation s on s.month_name   =  r.month_name
left join summ_withdrawl w on w.month_name   = r.month_name
order by r.month_name ;

with in_amount as(
select c.customer_id  ,coalesce(sum(o.amount ),0.00) as summ_in_transfer from customers c
left join accounts a on a.customer_id   = c.customer_id
left join operations o  on o.account_id   = a.account_id and  o.operation_type in ('DEPOSIT','TRANSFER_IN')
group by c.customer_id ,c.full_name
),
out_amount as(
select c.customer_id ,coalesce(sum(amount),0.00) as summ_out_transfer from customers c
left join accounts a on a.customer_id  = c.customer_id
left join operations o  on o.account_id   = a.account_id and o.operation_type  in ('WITHDRAWAL','TRANSFER_OUT')
group by c.customer_id ,c.full_name
)
select c.full_name ,i.summ_in_transfer ,o.summ_out_transfer  from customers c
join in_amount i on c.customer_id  = i.customer_id
join out_amount o on o.customer_id = c.customer_id ;

with summary_balance_clients as(
select c.full_name,coalesce(sum(a.balance),0.00) as summ_all_balances_for_client from customers c
left join accounts a  on c.customer_id  = a.customer_id
group by c.customer_id , c.full_name )
select full_name ,summ_all_balances_for_client from summary_balance_clients
where summ_all_balances_for_client > (select avg(summ_all_balances_for_client)from summary_balance_clients);
