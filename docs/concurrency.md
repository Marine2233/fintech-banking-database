## Эксперимент 1. Видимость неподтверждённых данных

### 1. Первоначальное состояние
* **СУБД:** PostgreSQL (`transaction_isolation = read committed`).
* **Соединение A:** `6136` (режим Manual Commit).
* **Соединение B:** `17996` (режим Manual Commit).

### 2. Команды A 
begin;
select a.balance from accounts a
where a.account_number  ='TEST_ACC_001';

update accounts a
set balance = a.balance - 500
where a.account_number = 'TEST_ACC_001';

select a.balance from accounts a
where a.account_number  ='TEST_ACC_001';
rollback;

###  Команды Б
SELECT pg_backend_pid();
select a.balance from accounts a
where a.account_number  ='TEST_ACC_001';


### 3. Наблюдаемый результат
* **Шаг 2 (до `COMMIT` в A):** запрос в B вернул `41000` без ожидания блокировки. Изменение `40500` не видно.

### 4. Объяснение поведения PostgreSQL
* **MVCC:** при выполнении `UPDATE` в A PostgreSQL создаёт новую версию строки (`40500`, `xmin` = ID транзакции A), сохраняя старую версию (`41000.00`).
* Чтение в B не блокируется записью в A и обращается к последней подтверждённой версии кортежа.
* 
* **READ COMMITTED:** каждый `SELECT` внутри транзакции видит только данные, зафиксированные (`COMMIT`)
* до начала выполнения этого конкретного запроса. Аномалия Dirty Read (грязное чтение) невозможна.

## Эксперимент 2. Уровень изоляции READ COMMITTED (Non-repeatable Read)
# Окно А
begin;
select a.balance from accounts a
where a.account_number  ='TEST_ACC_001';

SELECT a.balance
FROM accounts a
WHERE a.account_number = 'TEST_ACC_001';
COMMIT;

# Окно Б
BEGIN;
UPDATE accounts a
SET balance = a.balance - 500
WHERE a.account_number = 'TEST_ACC_001';
COMMIT;

### 3. Наблюдаемый результат
* **Шаг 1 (первое чтение в A):** вернулось значение `40500.00`.
* **Шаг 2 (изменение в Б):** списано `500.00`, транзакция зафиксирована (`COMMIT`).
* **Шаг 3 (повторное чтение в A внутри той же транзакции):** вернулось новое значение `40000.00`.

### 4. Объяснение поведения PostgreSQL
* На уровне изоляции `READ COMMITTED` PostgreSQL строит новый снимок данных (snapshot)
* перед началом каждого отдельного запроса внутри транзакции, а не один раз на всю транзакцию.
* На Шаге 1 актуальным подтверждённым значением было `40500.00`.
* После выполнения `COMMIT` в сессии Б новая версия строки (`40000.00`) получила статус подтверждённой.
* При повторном `SELECT` на Шаге 3 сессия A получила новый снимок и увидела обновлённый баланс.
* Данное поведение демонстрирует аномалию **Non-repeatable Read (неповторяющееся чтение)**: 
* два идентичных запроса в рамках одной транзакции вернули разные результаты.

## Эксперимент 3. Уровень изоляции REPEATABLE READ
# Окно А
begin;
SELECT a.balance
FROM accounts a
WHERE a.account_number = 'TEST_ACC_001';

SELECT a.balance
FROM accounts a
WHERE a.account_number = 'TEST_ACC_001';
COMMIT;

SELECT a.balance
FROM accounts a
WHERE a.account_number = 'TEST_ACC_001';
COMMIT;

# Окно Б
BEGIN;
UPDATE accounts a
SET balance = a.balance - 500
WHERE a.account_number = 'TEST_ACC_001';
COMMIT;

### 3. Наблюдаемый результат
* **Шаг 1 (первое чтение в A):** вернулось `40500.00`.
* **Шаг 2 (изменение в B):** баланс уменьшен до `40000.00` и зафиксирован (`COMMIT`).
* **Шаг 3 (повторное чтение в A до `COMMIT`):** вернулось прежнее значение `40500.00`.
* **Шаг 4 (чтение в A после завершения транзакции):** вернулось фактическое значение `40000.00`.

### 4. Объяснение поведения PostgreSQL
* уровень `REPEATABLE READ` фиксирует снимок данных (snapshot) 
*один раз — в момент выполнения первого запроса внутри транзакции** (Шаг 1) и использует его до конца этой транзакции.
* Несмотря на то, что сессия B создала и зафиксировала новую версию строки (`40000.00`),
* механизм MVCC сохранил версию `40500.00`, актуальную на момент старта снимка транзакции A.
* На Шаге 3 сессия A продолжила читать свой замороженный снимок и снова получила `40500.00`.
* Таким образом, аномалия **Non-repeatable Read полностью исключена**. 
* Новые данные стали видны сессии A только после закрытия транзакции и открытия новой (Шаг 4).

## Эксперимент 4. Конкурентное списание
# Окно А
BEGIN;
UPDATE accounts
SET balance = 10000.00
WHERE account_number = 'TEST_ACC_001';
COMMIT;

begin;
UPDATE accounts
SET balance = balance - 7000.00
WHERE account_number = 'TEST_ACC_001'
AND balance >= 7000.00
RETURNING account_number, balance;

commit;

BEGIN;
UPDATE accounts SET balance = 41000.00 WHERE account_number = 'TEST_ACC_001';
COMMIT;

# Окно Б
BEGIN;
UPDATE accounts
SET balance = balance - 7000.00
WHERE account_number = 'TEST_ACC_001'
AND balance >= 7000.00
RETURNING account_number, balance;
ROLLBACK;
SELECT account_number, balance
FROM accounts
WHERE account_number = 'TEST_ACC_001';
COMMIT;

### 3. Наблюдаемый результат
* **Сессия A:** условный `UPDATE` обновил `1` строку,
* баланс уменьшен до `3000.00`. Операция успешно зафиксирована.
* **Сессия B:** при выполнении `UPDATE` на Шаге 2 сессия перешла в состояние ожидания блокировки строки.
* После `COMMIT` в сессии A запрос в B мгновенно завершился, что означает логический отказ в списании.
* **Проверка баланса:** итоговый остаток на счёте составил ровно `3000.00`.
* Отрицательный баланс не допущен, зафиксирована ровно одна успешная операция списания.

### 4. Объяснение поведения PostgreSQL
* При выполнении `UPDATE` сессия A автоматически накладывает блокировку уровня строки (`ROW EXCLUSIVE`) на запись
* до конца своей транзакции.
* Когда сессия B пытается обновить ту же строку на уровне изоляции `READ COMMITTED`,
* PostgreSQL видит активную блокировку и приостанавливает выполнение запроса B до завершения транзакции A.
* После выполнения `COMMIT` в A сессия B разблокируется, перечитывает актуальную подтверждённую версию строки
* (с балансом `3000.00`) и заново проверяет условие `WHERE balance >= 7000.00`.
* Так как `3000.00 < 7000.00`, условие становится ложным и обновление не выполняется.
* Использование атомарного условного `UPDATE` (или пессимистичной блокировки `SELECT ... FOR UPDATE`)
* полностью исключает состояние гонки (Race Condition) и двойное списание средств.

#### Сценарий 5.1: Ожидание снятия блокировки и успешное завершение B

# Окно 1
BEGIN;
SELECT account_number, balance 
FROM accounts 
WHERE account_number = 'TEST_ACC_001' 
FOR UPDATE;

COMMIT

# Окно 2
BEGIN;
SET LOCAL lock_timeout = '15s';
UPDATE accounts SET balance = balance + 100.00 WHERE account_number = 'TEST_ACC_001';
COMMIT;

#### Сценарий 5.2: Истечение `lock_timeout` и завершение B с ошибкой

# Окно 1
BEGIN;
SELECT account_number, balance 
FROM accounts 
WHERE account_number = 'TEST_ACC_001' 
FOR UPDATE;

COMMIT;

# Окно 2 
BEGIN;
SET LOCAL lock_timeout = '3s';
UPDATE accounts SET balance = balance + 100.00 WHERE account_number = 'TEST_ACC_001';
ROLLBACK;

### 3. Наблюдаемый результат
* **Сценарий 5.1:** после выполнения `SELECT ... FOR UPDATE` в Окне 1 
* запрос `UPDATE` в Окне 2 перешёл в режим ожидания.
* Сразу после `COMMIT` в Окне 1 запрос в Окне 2 разблокировался, обновил 1 строку (`3100.00`) и зафиксировался.
* 
* **Сценарий 5.2:** по истечении 3 секунд PostgreSQL прервал запрос в Окне 2 с ошибкой.
* Транзакция перешла в состояние `aborted` и была завершена командой `ROLLBACK`.

### 4. Объяснение поведения PostgreSQL
* Конструкция `SELECT ... FOR UPDATE` накладывает эксклюзивную блокировку уровня строки до конца транзакции.
* Обычные `SELECT` не блокируются благодаря MVCC, но любые операции изменения (`UPDATE`, `DELETE`) 
* или захвата блокировки (`FOR UPDATE`) в других сессиях встают в очередь.
* Параметр `lock_timeout` ограничивает время ожидания снятия блокировки,
* защищая пул соединений приложения от зависания при долгих транзакциях.

## Эксперимент 6. Взаимная блокировка (Deadlock)


#### Часть 1: Разнонаправленный захват (воспроизведение Deadlock)

# Окно 1 
BEGIN;
UPDATE accounts SET balance = 10000.00 WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');
COMMIT;

BEGIN;
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_001' FOR UPDATE;
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_002' FOR UPDATE;


# Окно 2 
BEGIN;
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_002' FOR UPDATE;
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_001' FOR UPDATE;


# Окно 1 и Окно 2 
ROLLBACK; 
ROLLBACK;

#### Часть 2: Единый порядок захвата (предотвращение Deadlock)

# Окно 1 
BEGIN;
SELECT account_number, balance 
FROM accounts 
WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002') 
ORDER BY account_number ASC 
FOR UPDATE;
COMMIT;

# Окно 2 
BEGIN;
SELECT account_number, balance 
FROM accounts 
WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002') 
ORDER BY account_number ASC 
FOR UPDATE;
COMMIT;

### 3. Наблюдаемый результат
* **Часть 1:** на Шаге 4 возникла взаимная блокировка. 
* Через ~1 секунду (`deadlock_timeout`) PostgreSQL прервал одну из транзакций с ошибкой, 
* разблокировав вторую. Обе транзакции завершены.
* **Часть 2:** при едином порядке захвата ORDER BY дедлок не возник —
* транзакция в Окне 2 штатно дождалась завершения Окна 1 и выполнилась.

### 4. Объяснение поведения PostgreSQL
* При разнонаправленном захвате транзакции образовали цикл в графе ожиданий.
* Фоновый детектор дедлоков PostgreSQL по истечении `deadlock_timeout` (1 с)
* обнаружил цикл и откатил транзакцию-жертву.
* Отсутствие короткого `lock_timeout` позволило именно детектору дедлоков разрешить конфликт,
* не прерывая запрос раньше времени по таймауту `55P03`.
* 
* **Единый порядок захвата** (сортировка ключей по возрастанию перед `FOR UPDATE`) 
* выстраивает транзакции в линейную очередь на первом общем ресурсе,
* полностью исключая возникновение циклического ожидания.

## Эксперимент 7. Уровень изоляции SERIALIZABLE 

# Окно 1
BEGIN;
UPDATE accounts SET balance = 10000.00 WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');
COMMIT;
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT SUM(balance) AS total_balance FROM accounts WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');

UPDATE accounts SET balance = balance - 6000.00 WHERE account_number = 'TEST_ACC_001';
COMMIT;

BEGIN;
UPDATE accounts SET balance = 41000.00 WHERE account_number = 'TEST_ACC_001';
UPDATE accounts SET balance = 10000.00 WHERE account_number = 'TEST_ACC_002';
COMMIT;

# Окно 2
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT SUM(balance) AS total_balance FROM accounts WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');

UPDATE accounts SET balance = balance - 6000.00 WHERE account_number = 'TEST_ACC_002';
COMMIT;
ROLLBACK;
SELECT SUM(balance) AS total_balance FROM accounts WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');
COMMIT;

### 3. Наблюдаемый результат
* Обе транзакции прочитали исходную сумму `20000.00` и изменили разные строки без блокировок.
* Транзакция в Окне 1 успешно выполнила `COMMIT` (баланс `'TEST_ACC_001'` стал `4000.00`).
* При попытке `COMMIT` в Окне 2 PostgreSQL вернул ошибку.
* После отката итоговая сумма составила `14000.00` (правило `>= 10000.00` сохранено).

### 4. Объяснение поведения PostgreSQL
* На уровнях `READ COMMITTED` и `REPEATABLE READ` обе транзакции зафиксировались бы,
* породив аномалию **Write Skew (асимметрия записи)** и нарушив инвариант (сумма стала бы `8000.00 < 10000.00`).
* В режиме `SERIALIZABLE` PostgreSQL отслеживает зависимости чтения-записи
* между транзакциями и откатывает вторую транзакцию,
* так как результат их одновременной работы не эквивалентен последовательному выполнению.
* 
* **Необходимость повторного выполнения (Retry):** ошибка `SQLSTATE 40001` является штатной защитой целостности,
* а не сбоем. Код приложения обязан перехватить `40001` и перезапустить транзакцию заново:
* при повторном запуске она прочитает актуальную сумму `14000.00` и корректно откажет в списании.
