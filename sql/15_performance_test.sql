
CREATE TABLE operations_load_test (
    LIKE operations
    INCLUDING DEFAULTS
    INCLUDING IDENTITY
    INCLUDING CONSTRAINTS
);

ALTER TABLE operations_load_test ADD PRIMARY KEY (operation_id);


WITH raw_data AS (
    SELECT
        gs AS row_num,
        -- Случайный account_id от 1 до 1000
        (floor(random() * 1000) + 1)::bigint AS account_id,

        -- Случайный из 4 разрешённых типов операций
        (ARRAY['DEPOSIT', 'WITHDRAWAL', 'TRANSFER_IN', 'TRANSFER_OUT'])[floor(random() * 4) + 1] AS operation_type,

        -- Сумма операции от 10.00 до 5000.00
        round((random() * 4990 + 10)::numeric, 2) AS amount,

        -- Начальный баланс от 5000.00 до 100000.00 (всегда >= amount, чтобы не уйти в минус)
        round((random() * 95000 + 5000)::numeric, 2) AS balance_before,

        -- Случайная дата за последний год
        NOW() - (random() * interval '365 days') AS created_at
    FROM generate_series(1, 100000) AS gs
)
INSERT INTO operations_load_test (
    account_id,
    transfer_id,
    operation_type,
    amount,
    balance_before,
    balance_after,
    created_at,
    description
)
SELECT
    account_id,
    -- transfer_id заполняем только для переводов (используем row_num для уникальности)
    CASE
        WHEN operation_type IN ('TRANSFER_IN', 'TRANSFER_OUT') THEN row_num
        ELSE NULL
    END AS transfer_id,
    operation_type,
    amount,
    balance_before,
    -- Строгий расчёт balance_after под constraint check_balance_for_Operation_type
    CASE
        WHEN operation_type IN ('DEPOSIT', 'TRANSFER_IN') THEN balance_before + amount
        ELSE balance_before - amount
    END AS balance_after,
    created_at,
    'Load test operation #' || row_num AS description
FROM raw_data;

ANALYZE operations_load_test;

SELECT count(*) AS total_rows FROM operations_load_test;
