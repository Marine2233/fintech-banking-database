-- ============================================================================
-- ЭКСПЕРИМЕНТ 1
-- ============================================================================
BEGIN;
UPDATE accounts SET balance = 45000.00 WHERE account_number = 'TEST_ACC_001';
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_001';

BEGIN;
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_001';

COMMIT;

SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_001';
COMMIT;

BEGIN;
UPDATE accounts SET balance = 41000.00 WHERE account_number = 'TEST_ACC_001';
COMMIT;


-- ============================================================================
-- ЭКСПЕРИМЕНТ 2
-- ============================================================================
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT a.balance FROM accounts a WHERE a.account_number = 'TEST_ACC_001';

BEGIN;
UPDATE accounts a SET balance = a.balance - 500.00 WHERE a.account_number = 'TEST_ACC_001';
COMMIT;

SELECT a.balance FROM accounts a WHERE a.account_number = 'TEST_ACC_001';
COMMIT;


-- ============================================================================
-- ЭКСПЕРИМЕНТ 3
-- ============================================================================
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT a.balance FROM accounts a WHERE a.account_number = 'TEST_ACC_001';

BEGIN;
UPDATE accounts a SET balance = a.balance - 500.00 WHERE a.account_number = 'TEST_ACC_001';
COMMIT;

SELECT a.balance FROM accounts a WHERE a.account_number = 'TEST_ACC_001';
COMMIT;

SELECT a.balance FROM accounts a WHERE a.account_number = 'TEST_ACC_001';
COMMIT;


-- ============================================================================
-- ЭКСПЕРИМЕНТ 4
-- ============================================================================
BEGIN;
UPDATE accounts SET balance = 10000.00 WHERE account_number = 'TEST_ACC_001';
COMMIT;

BEGIN;
UPDATE accounts
SET balance = balance - 7000.00
WHERE account_number = 'TEST_ACC_001' AND balance >= 7000.00
RETURNING account_number, balance;

BEGIN;
UPDATE accounts
SET balance = balance - 7000.00
WHERE account_number = 'TEST_ACC_001' AND balance >= 7000.00
RETURNING account_number, balance;

COMMIT;

ROLLBACK;
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_001';
COMMIT;


-- ============================================================================
-- ЭКСПЕРИМЕНТ 5
-- ============================================================================

-- Сценарий 5.1
BEGIN;
SELECT account_number, balance
FROM accounts
WHERE account_number = 'TEST_ACC_001'
FOR UPDATE;

BEGIN;
SET LOCAL lock_timeout = '15s';
UPDATE accounts SET balance = balance + 100.00 WHERE account_number = 'TEST_ACC_001';

COMMIT;

COMMIT;

-- Сценарий 5.2
BEGIN;
SELECT account_number, balance
FROM accounts
WHERE account_number = 'TEST_ACC_001'
FOR UPDATE;

BEGIN;
SET LOCAL lock_timeout = '3s';
UPDATE accounts SET balance = balance + 100.00 WHERE account_number = 'TEST_ACC_001';

ROLLBACK;

COMMIT;


-- ============================================================================
-- ЭКСПЕРИМЕНТ 6
-- ============================================================================
BEGIN;
UPDATE accounts SET balance = 10000.00 WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');
COMMIT;

-- Часть 1
BEGIN;
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_001' FOR UPDATE;

BEGIN;
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_002' FOR UPDATE;

SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_002' FOR UPDATE;

SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_001' FOR UPDATE;

ROLLBACK;
ROLLBACK;

-- Часть 2
BEGIN;
SELECT account_number, balance
FROM accounts
WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002')
ORDER BY account_number ASC
FOR UPDATE;

BEGIN;
SELECT account_number, balance
FROM accounts
WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002')
ORDER BY account_number ASC
FOR UPDATE;

COMMIT;
COMMIT;

-- ============================================================================
-- ЭКСПЕРИМЕНТ 7
-- ============================================================================
BEGIN;
UPDATE accounts SET balance = 10000.00 WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');
COMMIT;

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT SUM(balance) AS total_balance FROM accounts WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT SUM(balance) AS total_balance FROM accounts WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');

UPDATE accounts SET balance = balance - 6000.00 WHERE account_number = 'TEST_ACC_001';

UPDATE accounts SET balance = balance - 6000.00 WHERE account_number = 'TEST_ACC_002';

COMMIT;

COMMIT;

ROLLBACK;
SELECT SUM(balance) AS total_balance FROM accounts WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');
COMMIT;

BEGIN;
UPDATE accounts SET balance = 41000.00 WHERE account_number = 'TEST_ACC_001';
UPDATE accounts SET balance = 10000.00 WHERE account_number = 'TEST_ACC_002';
COMMIT;

-- ============================================================================
-- ЭКСПЕРИМЕНТ 5
-- ============================================================================

-- Сценарий 5.1
BEGIN;
SELECT account_number, balance
FROM accounts
WHERE account_number = 'TEST_ACC_001'
FOR UPDATE;

BEGIN;
SET LOCAL lock_timeout = '15s';
UPDATE accounts SET balance = balance + 100.00 WHERE account_number = 'TEST_ACC_001';

COMMIT;

COMMIT;

-- Сценарий 5.2
BEGIN;
SELECT account_number, balance
FROM accounts
WHERE account_number = 'TEST_ACC_001'
FOR UPDATE;

BEGIN;
SET LOCAL lock_timeout = '3s';
UPDATE accounts SET balance = balance + 100.00 WHERE account_number = 'TEST_ACC_001';

ROLLBACK;

COMMIT;


-- ============================================================================
-- ЭКСПЕРИМЕНТ 6
-- ============================================================================
BEGIN;
UPDATE accounts SET balance = 10000.00 WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');
COMMIT;

-- Часть 1
BEGIN;
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_001' FOR UPDATE;

BEGIN;
SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_002' FOR UPDATE;

SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_002' FOR UPDATE;

SELECT account_number, balance FROM accounts WHERE account_number = 'TEST_ACC_001' FOR UPDATE;

ROLLBACK;
ROLLBACK;

-- Часть 2
BEGIN;
SELECT account_number, balance
FROM accounts
WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002')
ORDER BY account_number ASC
FOR UPDATE;

BEGIN;
SELECT account_number, balance
FROM accounts
WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002')
ORDER BY account_number ASC
FOR UPDATE;

COMMIT;
COMMIT;


-- ============================================================================
-- ЭКСПЕРИМЕНТ 7
-- ============================================================================
BEGIN;
UPDATE accounts SET balance = 10000.00 WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');
COMMIT;

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT SUM(balance) AS total_balance FROM accounts WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT SUM(balance) AS total_balance FROM accounts WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');

UPDATE accounts SET balance = balance - 6000.00 WHERE account_number = 'TEST_ACC_001';

UPDATE accounts SET balance = balance - 6000.00 WHERE account_number = 'TEST_ACC_002';

COMMIT;

COMMIT;

ROLLBACK;
SELECT SUM(balance) AS total_balance FROM accounts WHERE account_number IN ('TEST_ACC_001', 'TEST_ACC_002');
COMMIT;

BEGIN;
UPDATE accounts SET balance = 41000.00 WHERE account_number = 'TEST_ACC_001';
UPDATE accounts SET balance = 10000.00 WHERE account_number = 'TEST_ACC_002';
COMMIT;
