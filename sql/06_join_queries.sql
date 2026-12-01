select a.account_number, c.full_name, c.email
from accounts a
left join customers c on a.customer_id = c.customer_id
order by a.account_number;

select c.full_name, a.account_number
from customers c
left join accounts a on c.customer_id = a.customer_id
order by c.full_name, a.account_id;

select c.full_name
from customers c
left join accounts a on a.customer_id = c.customer_id
where a.account_id is null
order by c.customer_id;

select o.operation_id, a.account_number, c.full_name
from operations o
join accounts a on o.account_id = a.account_id
join customers c on a.customer_id = c.customer_id
order by o.operation_id, o.created_at;

select c.full_name, c.customer_segment, o.description, o.operation_type, o.created_at
from operations o
join accounts a on a.account_id = o.account_id
join customers c on a.customer_id = c.customer_id
where c.customer_segment = 'PREMIUM'
order by c.full_name, o.created_at;

select a.account_number, o.operation_id
from accounts a
left join operations o on o.account_id = a.account_id
order by a.account_number, o.operation_id;

select ash.old_status, ash.new_status, a.account_number, c.full_name
from account_status_history ash
left join accounts a on a.account_id = ash.account_id
left join customers c on c.customer_id = a.customer_id
order by ash.changed_at, ash.history_id;

select c.full_name, t.status, a.account_number as from_account, a2.account_number as to_account, t.amount
from transfers t
join accounts a on a.account_id = t.from_account_id
join accounts a2 on a2.account_id = t.to_account_id
join customers c on a.customer_id = c.customer_id
where t.status = 'COMPLETED'
order by t.completed_at;

select a.account_number as num_from, a2.account_number as num_to, c.full_name
from transfers t
join accounts a on t.from_account_id = a.account_id
join accounts a2 on a2.account_id = t.to_account_id
join customers c on c.customer_id = a.customer_id
where a.customer_id = a2.customer_id
order by c.full_name;

select t.amount, c.full_name as from_client, a.account_number as from_num, c2.full_name as to_client, a2.account_number as to_num
from transfers t
join accounts a on a.account_id = t.from_account_id
join accounts a2 on a2.account_id = t.to_account_id
join customers c on c.customer_id = a.customer_id
join customers c2 on c2.customer_id = a2.customer_id
where t.status = 'COMPLETED' and c.customer_id != c2.customer_id
order by t.completed_at;

select c.full_name, a.account_number
from customers c
left join accounts a on c.customer_id = a.customer_id
order by c.full_name, a.account_id;

select c.full_name, a.account_number
from accounts a
right join customers c on c.customer_id = a.customer_id
order by c.full_name, a.account_id;

select c.full_name, a1.account_number as first_account, a2.account_number as second_account
from accounts a1
join accounts a2 on a1.customer_id = a2.customer_id and a1.account_id < a2.account_id
join customers c on c.customer_id = a1.customer_id
order by c.full_name, a1.account_id, a2.account_id;

select t.account_type, s.customer_segment
from (values ('CURRENT'), ('SAVINGS'), ('DEPOSIT')) as t(account_type)
cross join (values ('STANDARD'), ('PREMIUM'), ('VIP')) as s(customer_segment);

select s1.customer_id as sender, s2.customer_id as receiver
from (
    select distinct a.customer_id
    from transfers t
    join accounts a on a.account_id = t.from_account_id
    where t.status = 'COMPLETED'
) s1
full outer join (
    select distinct a.customer_id
    from transfers t
    join accounts a on a.account_id = t.to_account_id
    where t.status = 'COMPLETED'
) s2 on s1.customer_id = s2.customer_id
where s1.customer_id is null or s2.customer_id is null;

select c.full_name, a.account_number, a.status
from customers c
left join accounts a on c.customer_id = a.customer_id and a.status = 'BLOCKED'
order by c.full_name;

select c.full_name, a.account_number, a.status
from customers c
left join accounts a on c.customer_id = a.customer_id
where a.status = 'BLOCKED'
order by c.full_name;