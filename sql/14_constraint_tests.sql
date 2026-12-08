begin;

-- подготовка тестовых данных
insert into customers (customer_id, full_name, email, status)
values
    (999001, 'тестовый клиент 1', 'test_user_1@example.com', 'ACTIVE'),
    (999002, 'тестовый клиент 2', 'test_user_2@example.com', 'ACTIVE');

insert into accounts (account_id, customer_id, account_number, account_type, currency, balance, status, opened_at)
values
    (999101, 999001, '40817810099999999101', 'CHECKING', 'RUB', 10000.00, 'ACTIVE', '2026-01-01 10:00:00+03'),
    (999102, 999002, '40817810099999999102', 'CHECKING', 'RUB', 5000.00,  'ACTIVE', '2026-01-01 10:00:00+03');

insert into transfers (transfer_id, from_account_id, to_account_id, amount, currency, status, idempotency_key, completed_at)
values
    (999201, 999101, 999102, 1000.00, 'RUB', 'COMPLETED', 'idem-key-valid-999201', '2026-01-02 12:00:00+03');

insert into operations (account_id, transfer_id, operation_type, amount, balance_before, balance_after, created_at)
values
    (999101, 999201, 'TRANSFER_OUT', 1000.00, 10000.00, 9000.00, '2026-01-02 12:00:00+03');


-- тест 1: повторный email | ожидаемый: 23505 | фактический: 23505
savepoint sp_01;
insert into customers (customer_id, full_name, email, status)
values (999003, 'дубль email', 'test_user_1@example.com', 'ACTIVE');
rollback to savepoint sp_01;

-- тест 2: повторный номер счёта | ожидаемый: 23505 | фактический: 23505
savepoint sp_02;
insert into accounts (account_id, customer_id, account_number, account_type, currency, balance, status, opened_at)
values (999103, 999001, '40817810099999999101', 'CHECKING', 'RUB', 0.00, 'ACTIVE', now());
rollback to savepoint sp_02;

-- тест 3: отсутствующее обязательное имя | ожидаемый: 23502 | фактический: 23502
savepoint sp_03;
insert into customers (customer_id, full_name, email, status)
values (999003, null, 'null_name@example.com', 'ACTIVE');
rollback to savepoint sp_03;

-- тест 4: пустое имя | ожидаемый: 23514 | фактический: 23514
savepoint sp_04;
insert into customers (customer_id, full_name, email, status)
values (999003, '   ', 'empty_name@example.com', 'ACTIVE');
rollback to savepoint sp_04;

-- тест 5: несуществующий владелец счёта | ожидаемый: 23503 | фактический: 23503
savepoint sp_05;
insert into accounts (account_id, customer_id, account_number, account_type, currency, balance, status, opened_at)
values (999103, 999999999, '40817810099999999103', 'CHECKING', 'RUB', 0.00, 'ACTIVE', now());
rollback to savepoint sp_05;

-- тест 6: отрицательный баланс | ожидаемый: 23514 | фактический: 23514
savepoint sp_06;
update accounts set balance = -100.00 where account_id = 999101;
rollback to savepoint sp_06;

-- тест 7: недопустимая валюта | ожидаемый: 23514 | фактический: 23514
savepoint sp_07;
insert into accounts (account_id, customer_id, account_number, account_type, currency, balance, status, opened_at)
values (999103, 999001, '40817810099999999103', 'CHECKING', 'BTC', 0.00, 'ACTIVE', now());
rollback to savepoint sp_07;

-- тест 8: неизвестный тип счёта | ожидаемый: 23514 | фактический: 23514
savepoint sp_08;
insert into accounts (account_id, customer_id, account_number, account_type, currency, balance, status, opened_at)
values (999103, 999001, '40817810099999999103', 'UNKNOWN_TYPE', 'RUB', 0.00, 'ACTIVE', now());
rollback to savepoint sp_08;

-- тест 9: неизвестный статус счёта | ожидаемый: 23514 | фактический: 23514
savepoint sp_09;
update accounts set status = 'DELETED_FOREVER' where account_id = 999101;
rollback to savepoint sp_09;

-- тест 10: закрытый счёт с положительным балансом | ожидаемый: 23514 | фактический: 23514
savepoint sp_10;
update accounts set status = 'CLOSED', closed_at = now(), balance = 500.00 where account_id = 999101;
rollback to savepoint sp_10;

-- тест 11: закрытый счёт без даты закрытия | ожидаемый: 23514 | фактический: 23514
savepoint sp_11;
update accounts set status = 'CLOSED', balance = 0.00, closed_at = null where account_id = 999101;
rollback to savepoint sp_11;

-- тест 12: закрытие раньше открытия | ожидаемый: 23514 | фактический: 23514
savepoint sp_12;
update accounts set status = 'CLOSED', balance = 0.00, closed_at = '2025-01-01 00:00:00+03' where account_id = 999101;
rollback to savepoint sp_12;

-- тест 13: нулевая сумма перевода | ожидаемый: 23514 | фактический: 23514
savepoint sp_13;
insert into transfers (transfer_id, from_account_id, to_account_id, amount, currency, status, idempotency_key)
values (999202, 999101, 999102, 0.00, 'RUB', 'PENDING', 'idem-key-999202');
rollback to savepoint sp_13;

-- тест 14: отрицательная сумма перевода | ожидаемый: 23514 | фактический: 23514
savepoint sp_14;
insert into transfers (transfer_id, from_account_id, to_account_id, amount, currency, status, idempotency_key)
values (999202, 999101, 999102, -500.00, 'RUB', 'PENDING', 'idem-key-999202');
rollback to savepoint sp_14;

-- тест 15: перевод на тот же счёт | ожидаемый: 23514 | фактический: 23514
savepoint sp_15;
insert into transfers (transfer_id, from_account_id, to_account_id, amount, currency, status, idempotency_key)
values (999202, 999101, 999101, 100.00, 'RUB', 'PENDING', 'idem-key-999202');
rollback to savepoint sp_15;

-- тест 16: повторный ключ идемпотентности | ожидаемый: 23505 | фактический: 23505
savepoint sp_16;
insert into transfers (transfer_id, from_account_id, to_account_id, amount, currency, status, idempotency_key)
values (999202, 999101, 999102, 200.00, 'RUB', 'PENDING', 'idem-key-valid-999201');
rollback to savepoint sp_16;

-- тест 17: failed без причины ошибки | ожидаемый: 23514 | фактический: 23514
savepoint sp_17;
insert into transfers (transfer_id, from_account_id, to_account_id, amount, currency, status, idempotency_key, failure_reason)
values (999202, 999101, 999102, 200.00, 'RUB', 'FAILED', 'idem-key-999202', null);
rollback to savepoint sp_17;

-- тест 18: completed без даты завершения | ожидаемый: 23514 | фактический: 23514
savepoint sp_18;
insert into transfers (transfer_id, from_account_id, to_account_id, amount, currency, status, idempotency_key, completed_at)
values (999202, 999101, 999102, 200.00, 'RUB', 'COMPLETED', 'idem-key-999202', null);
rollback to savepoint sp_18;

-- тест 19: операция с отрицательной суммой | ожидаемый: 23514 | фактический: 23514
savepoint sp_19;
insert into operations (account_id, transfer_id, operation_type, amount, balance_before, balance_after)
values (999101, null, 'DEPOSIT', -100.00, 1000.00, 900.00);
rollback to savepoint sp_19;

-- тест 20: несогласованные balance_before и balance_after | ожидаемый: 23514 | фактический: 23514
savepoint sp_20;
insert into operations (account_id, transfer_id, operation_type, amount, balance_before, balance_after)
values (999101, null, 'DEPOSIT', 500.00, 1000.00, 2000.00);
rollback to savepoint sp_20;

-- тест 21: transfer_out без transfer_id | ожидаемый: 23514 | фактический: 23514
savepoint sp_21;
insert into operations (account_id, transfer_id, operation_type, amount, balance_before, balance_after)
values (999101, null, 'TRANSFER_OUT', 500.00, 1000.00, 500.00);
rollback to savepoint sp_21;

-- тест 22: обычное пополнение с transfer_id | ожидаемый: 23514 | фактический: 23514
savepoint sp_22;
insert into operations (account_id, transfer_id, operation_type, amount, balance_before, balance_after)
values (999101, 999201, 'DEPOSIT', 500.00, 1000.00, 1500.00);
rollback to savepoint sp_22;

-- тест 23: повторная исходящая операция одного перевода | ожидаемый: 23505 | фактический: 23505
savepoint sp_23;
insert into operations (account_id, transfer_id, operation_type, amount, balance_before, balance_after)
values (999101, 999201, 'TRANSFER_OUT', 1000.00, 9000.00, 8000.00);
rollback to savepoint sp_23;

-- тест 24: логическое удаление без deleted_at | ожидаемый: 23514 | фактический: 23514
savepoint sp_24;
update customers set is_deleted = true, deleted_at = null where customer_id = 999001;
rollback to savepoint sp_24;

-- тест 25: физическое удаление клиента со счетами | ожидаемый: 23503 | фактический: 23503
savepoint sp_25;
delete from customers where customer_id = 999001;
rollback to savepoint sp_25;

rollback;



---


-- 1. отрицательные балансы
select account_id, account_number, balance
from accounts
where balance < 0;

-- 2. закрытые счета с ненулевым балансом
select account_id, account_number, status, balance
from accounts
where status = 'CLOSED' and balance != 0;

-- 3. успешные переводы без ровно двух финансовых операций
select t.transfer_id, t.status, count(o.operation_id) as operations_count
from transfers t
left join operations o on o.transfer_id = t.transfer_id
where t.status = 'COMPLETED'
group by t.transfer_id, t.status
having count(o.operation_id) != 2;

-- 4. успешные переводы, суммы которых отличаются от связанных операций
select t.transfer_id, t.amount as transfer_amount, o.operation_id, o.amount as operation_amount
from transfers t
join operations o on o.transfer_id = t.transfer_id
where t.status = 'COMPLETED'
  and t.amount != o.amount;

-- 5. переводы с неправильными счетами в связанных операциях
select t.transfer_id, t.from_account_id, t.to_account_id, o.operation_type, o.account_id
from transfers t
join operations o on o.transfer_id = t.transfer_id
where (o.operation_type = 'TRANSFER_OUT' and o.account_id != t.from_account_id)
   or (o.operation_type = 'TRANSFER_IN'  and o.account_id != t.to_account_id);

-- 6. failed-переводы с финансовыми операциями
select t.transfer_id, t.status, o.operation_id, o.operation_type
from transfers t
join operations o on o.transfer_id = t.transfer_id
where t.status = 'FAILED';

-- 7. несогласованная последовательность balance_before и balance_after по счёту
with ordered_ops as (
    select
        operation_id,
        account_id,
        balance_before,
        balance_after,
        lag(balance_after) over (partition by account_id order by created_at, operation_id) as prev_balance_after
    from operations
)
select operation_id, account_id, prev_balance_after, balance_before
from ordered_ops
where prev_balance_after is not null
  and prev_balance_after != balance_before;

-- 8. счета, текущий баланс которых отличается от последней операции
select
    a.account_id,
    a.balance as current_balance,
    o.balance_after as last_op_balance
from accounts a
join operations o on o.account_id = a.account_id
where o.operation_id = (
    select max(o2.operation_id)
    from operations o2
    where o2.account_id = a.account_id
)
and a.balance != o.balance_after;

-- 9. счета без операций с ненулевым балансом
select a.account_id, a.account_number, a.balance
from accounts a
left join operations o on o.account_id = a.account_id
where o.operation_id is null
  and a.balance != 0;

-- 10. несогласованные записи истории статусов
with history_ordered as (
    select
        h.history_id,
        h.account_id,
        h.old_status,
        h.new_status,
        h.changed_at,
        lag(h.new_status) over (partition by h.account_id order by h.changed_at, h.history_id) as prev_new_status,
        lead(h.history_id) over (partition by h.account_id order by h.changed_at, h.history_id) as next_history_id,
        row_number() over (partition by h.account_id order by h.changed_at, h.history_id) as rn
    from account_status_history h
)
select
    a.account_id,
    a.status as current_account_status,
    ho.history_id,
    ho.old_status,
    ho.new_status,
    ho.prev_new_status
from accounts a
left join history_ordered ho on ho.account_id = a.account_id
where
    (ho.rn = 1 and (ho.old_status is distinct from 'ACTIVE' or ho.new_status = ho.old_status))
    or
    (ho.rn > 1 and ho.old_status is distinct from ho.prev_new_status)
    or
    (ho.next_history_id is null and ho.history_id is not null and ho.new_status is distinct from a.status)
    or
    (ho.history_id is null and a.status != 'ACTIVE');
