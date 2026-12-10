
WITH balance_history AS (
    SELECT
        o.operation_id,
        o.account_id,
        o.created_at,
        o.operation_type,
        o.amount,
        o.balance_after,
        lag(o.balance_after, 1, 0.00) OVER (
            PARTITION BY o.account_id
            ORDER BY o.created_at, o.operation_id
        ) AS prev_balance,
        CASE
            WHEN o.operation_type IN ('DEPOSIT', 'TRANSFER_IN') THEN o.amount
            WHEN o.operation_type IN ('WITHDRAWAL', 'TRANSFER_OUT') THEN -o.amount
            ELSE 0.00
        END AS signed_amount
    FROM operations o
)
SELECT
    operation_id,
    account_id,
    operation_type,
    prev_balance,
    signed_amount,
    balance_after AS actual_balance,
    (prev_balance + signed_amount) AS expected_balance
FROM balance_history;
WHERE balance_after != (prev_balance + signed_amount);


select o.account_id ,o.operation_type ,o.amount ,
sum(
case
	when o.operation_type in('DEPOSIT', 'TRANSFER_IN') then o.amount
	when o.operation_type in('WITHDRAWAL', 'TRANSFER_OUT') then -o.amount
	else 0.00
end )
over(partition by o.account_id order by o.created_at, o.operation_id rows between unbounded preceding and current row) as transfer_amount
from operations o ;

with dense_rank_query as(
select c.full_name ,a.account_number ,a.balance ,
dense_rank() over(order by a.balance )as dr from accounts a
join customers c on a.customer_id  = c.customer_id )
select dnq.full_name ,dnq.account_number ,dnq.balance,dnq.dr   from dense_rank_query dnq
order by dnq.balance desc;

with raitings_all_acc_nums_by_balance as(
select a.account_number as acc_num , a.balance as balance ,
rank() over(order by a.balance desc) as from_rank from accounts a
join customers c on c.customer_id  = a.customer_id )
select r.acc_num ,r.balance,r.from_rank   from ratings_all_acc_nums_by_balance   r
order by r.balance desc;

with three_account_num_client as(select a.account_id ,c.full_name ,a.account_number ,a.balance ,
row_number() over(partition by c.customer_id order by a.balance desc)as rn from accounts a
join customers c on c.customer_id  = a.customer_id )
select tc.account_id,tc.full_name  ,tc.account_number ,tc.balance from three_account_num_client tc
where tc.rn = 3
order by tc.balance desc;

with account_num as(
select distinct a.customer_id , a.account_number ,a.balance ,
row_number() over(partition by a.customer_id order by a.balance desc) as rn from accounts a )
select an.customer_id ,an.account_number ,an.balance  from account_num an
where an.rn <= 1
order by an.balance desc ;

select a.account_number , coalesce(a.balance,0.00) ,
row_number() over(order by a.balance desc ) from accounts a;

select
    o.operation_id,
    o.account_id,
    o.amount,
    round(avg(o.amount) over (partition by o.account_id), 2) as avg_account_amount,
    round(o.amount - avg(o.amount) over (partition by o.account_id), 2) as diff_from_avg
from operations o
order by o.account_id, o.created_at;

select o.created_at , lead(o.created_at ) over(partition by o.account_id order by o.created_at)as next_date from operations o;

select o.operation_id , o.created_at, lead(o.created_at ) over(partition by o.account_id order by o.created_at  )as next_date ,
lead(o.created_at)over(partition by o.account_id order by o.created_at  ) - o.created_at as time_result from operations o ;
