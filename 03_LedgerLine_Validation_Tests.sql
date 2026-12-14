-- =============================================================================
-- LedgerLine - Banking & Account Management System
-- Script 03: Integrity, Constraint, Boundary and Consistency Validation Tests
-- Platform : MySQL 8.0 (8.0.31+)
-- Note     : Run after Script 01 -> Script 02 with --force in mysql CLI (or Stop
--            on Errors OFF in Workbench). Every valid/boundary test prints its
--            outcome and immediately deletes/reverts its test row so the
--            sample data remains unchanged.
-- =============================================================================

USE LedgerLine;

SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';
SELECT @@sql_mode AS active_sql_mode;

-- =============================================================================
-- 1. VALID INPUT TESTS (V1 - V4)
-- =============================================================================

-- V1: Insert valid branch with NULL phone -> EXPECTED: ACCEPTED
INSERT INTO Branches (branch_code, branch_name, city, phone, opened_date)
VALUES ('LLB07', 'Test Branch', 'Surat', NULL, CURDATE());
SELECT 'V1 PASSED' AS test_outcome, branch_id, branch_code, branch_name, city, phone, opened_date
FROM Branches WHERE branch_code = 'LLB07';
DELETE FROM Branches WHERE branch_code = 'LLB07';

-- V2: Insert valid account relying on defaults (Active, 0.00) -> EXPECTED: ACCEPTED
INSERT INTO Accounts (account_number, branch_id, account_type, opening_date)
VALUES ('LL10000041', 1, 'Savings', CURDATE());
SELECT 'V2 PASSED' AS test_outcome, account_id, account_number, branch_id, account_type, balance, account_status
FROM Accounts WHERE account_number = 'LL10000041';
DELETE FROM Accounts WHERE account_number = 'LL10000041';

-- V3: Insert valid Joint holder on existing account -> EXPECTED: ACCEPTED
INSERT INTO Account_Holders (account_id, customer_id, holder_role, linked_date)
VALUES (5, 28, 'Joint', CURDATE());
SELECT 'V3 PASSED' AS test_outcome, account_id, customer_id, holder_role, linked_date
FROM Account_Holders WHERE account_id = 5 AND customer_id = 28;
DELETE FROM Account_Holders WHERE account_id = 5 AND customer_id = 28;

-- V4: Insert valid Posted deposit on account 2 (BR-13: balance unchanged without explicit UPDATE) -> EXPECTED: ACCEPTED
SELECT balance AS v4_account2_balance_before FROM Accounts WHERE account_id = 2;
INSERT INTO Account_Activity (
    account_id, activity_type, amount, activity_datetime,
    reference_code, channel, activity_status, remarks
)
VALUES (2, 'Deposit', 2500.50, NOW(), 'TXN-V4-0001', 'Branch', 'Posted', 'Validation test V4');
SELECT 'V4 PASSED' AS test_outcome, activity_id, account_id, activity_type, amount, reference_code, activity_status
FROM Account_Activity WHERE reference_code = 'TXN-V4-0001';
SELECT balance AS v4_account2_balance_after_insert FROM Accounts WHERE account_id = 2;
DELETE FROM Account_Activity WHERE reference_code = 'TXN-V4-0001';

-- =============================================================================
-- 2. INVALID INPUT TESTS (I1 - I9)
-- =============================================================================

-- I1: Duplicate account_number -> ERROR EXPECTED 1062
INSERT INTO Accounts (account_number, branch_id, account_type, opening_date)
VALUES ('LL10000001', 1, 'Savings', CURDATE());
SELECT 'I1 EXPECTED 1062 (Duplicate account_number)' AS test_outcome;

-- I2: Non-existent branch_id -> ERROR EXPECTED 1452
INSERT INTO Accounts (account_number, branch_id, account_type, opening_date)
VALUES ('LL10000042', 999, 'Savings', CURDATE());
SELECT 'I2 EXPECTED 1452 (Invalid FK branch_id=999)' AS test_outcome;

-- I3: Invalid account_type 'Premium' (chk_account_type) -> ERROR EXPECTED 3819
INSERT INTO Accounts (account_number, branch_id, account_type, opening_date)
VALUES ('LL10000043', 1, 'Premium', CURDATE());
SELECT 'I3 EXPECTED 3819 (chk_account_type)' AS test_outcome;

-- I4: Negative activity amount -500.00 (chk_amount) -> ERROR EXPECTED 3819
INSERT INTO Account_Activity (
    account_id, activity_type, amount, activity_datetime,
    reference_code, channel, activity_status, remarks
)
VALUES (1, 'Deposit', -500.00, NOW(), 'TXN-I4-0001', 'Branch', 'Posted', 'Negative amount test');
SELECT 'I4 EXPECTED 3819 (chk_amount)' AS test_outcome;

-- I5: Negative balance update -100.00 (chk_balance) -> ERROR EXPECTED 3819
UPDATE Accounts
SET balance = -100.00
WHERE account_id = 1;
SELECT 'I5 EXPECTED 3819 (chk_balance)' AS test_outcome;

-- I6: NULL full_name in Customers -> ERROR EXPECTED 1048
INSERT INTO Customers (full_name, date_of_birth, email, phone, city, joined_date)
VALUES (NULL, '1995-05-05', 'null.name@example.com', '9876590001', 'Delhi', '2025-01-01');
SELECT 'I6 EXPECTED 1048 (NULL full_name)' AS test_outcome;

-- I7: Duplicate primary key (1, 1) in Account_Holders -> ERROR EXPECTED 1062
INSERT INTO Account_Holders (account_id, customer_id, holder_role, linked_date)
VALUES (1, 1, 'Primary', CURDATE());
SELECT 'I7 EXPECTED 1062 (Duplicate PK in Account_Holders)' AS test_outcome;

-- I8: Delete parent branch_id=2 referenced by Accounts (ON DELETE RESTRICT) -> ERROR EXPECTED 1451
DELETE FROM Branches
WHERE branch_id = 2;
SELECT 'I8 EXPECTED 1451 (ON DELETE RESTRICT on Branches)' AS test_outcome;

-- I9: Customer under 18 years old on joined_date (chk_customer_age) -> ERROR EXPECTED 3819
INSERT INTO Customers (full_name, date_of_birth, email, phone, city, joined_date)
VALUES ('Underage Applicant', '2015-01-01', 'underage@example.com', '9876590002', 'Delhi', '2026-01-01');
SELECT 'I9 EXPECTED 3819 (chk_customer_age)' AS test_outcome;

-- =============================================================================
-- 3. BOUNDARY TESTS (B1 - B6b)
-- =============================================================================

-- B1: Smallest positive activity amount 0.01 -> EXPECTED: ACCEPTED
INSERT INTO Account_Activity (
    account_id, activity_type, amount, activity_datetime,
    reference_code, channel, activity_status, remarks
)
VALUES (2, 'Deposit', 0.01, NOW(), 'TXN-B1-0001', 'Online', 'Pending', 'Boundary test B1');
SELECT 'B1 PASSED' AS test_outcome, activity_id, amount, reference_code
FROM Account_Activity WHERE reference_code = 'TXN-B1-0001';
DELETE FROM Account_Activity WHERE reference_code = 'TXN-B1-0001';

-- B2: Zero activity amount 0.00 (chk_amount) -> ERROR EXPECTED 3819
INSERT INTO Account_Activity (
    account_id, activity_type, amount, activity_datetime,
    reference_code, channel, activity_status, remarks
)
VALUES (2, 'Deposit', 0.00, NOW(), 'TXN-B2-0001', 'Online', 'Pending', 'Boundary test B2');
SELECT 'B2 EXPECTED 3819 (amount = 0.00)' AS test_outcome;

-- B3: Minimum valid balance 0.00 -> EXPECTED: ACCEPTED
INSERT INTO Accounts (account_number, branch_id, account_type, opening_date, balance)
VALUES ('LL10000044', 1, 'Current', CURDATE(), 0.00);
SELECT 'B3 PASSED' AS test_outcome, account_number, account_type, balance
FROM Accounts WHERE account_number = 'LL10000044';
DELETE FROM Accounts WHERE account_number = 'LL10000044';

-- B4a: Maximum DECIMAL(12,2) balance 9999999999.99 -> EXPECTED: ACCEPTED
INSERT INTO Accounts (account_number, branch_id, account_type, opening_date, balance)
VALUES ('LL10000045', 1, 'Fixed', CURDATE(), 9999999999.99);
SELECT 'B4a PASSED' AS test_outcome, account_number, account_type, balance
FROM Accounts WHERE account_number = 'LL10000045';
DELETE FROM Accounts WHERE account_number = 'LL10000045';

-- B4b: Overflow DECIMAL(12,2) balance 10000000000.00 -> ERROR EXPECTED 1264
INSERT INTO Accounts (account_number, branch_id, account_type, opening_date, balance)
VALUES ('LL10000046', 1, 'Fixed', CURDATE(), 10000000000.00);
SELECT 'B4b EXPECTED 1264 (Out of range value for DECIMAL(12,2))' AS test_outcome;

-- B5a: Exact max length reference_code (20 chars) -> EXPECTED: ACCEPTED
INSERT INTO Account_Activity (
    account_id, activity_type, amount, activity_datetime,
    reference_code, channel, activity_status, remarks
)
VALUES (2, 'Deposit', 100.00, NOW(), 'ABCDEFGHIJKLMNOPQRST', 'Online', 'Pending', 'Boundary test B5a');
SELECT 'B5a PASSED' AS test_outcome, reference_code, CHAR_LENGTH(reference_code) AS len
FROM Account_Activity WHERE reference_code = 'ABCDEFGHIJKLMNOPQRST';
DELETE FROM Account_Activity WHERE reference_code = 'ABCDEFGHIJKLMNOPQRST';

-- B5b: Exceeds VARCHAR(20) reference_code (21 chars) -> ERROR EXPECTED 1406
INSERT INTO Account_Activity (
    account_id, activity_type, amount, activity_datetime,
    reference_code, channel, activity_status, remarks
)
VALUES (2, 'Deposit', 100.00, NOW(), 'ABCDEFGHIJKLMNOPQRSTU', 'Online', 'Pending', 'Boundary test B5b');
SELECT 'B5b EXPECTED 1406 (Data too long for reference_code)' AS test_outcome;

-- B6a: Exact 18th birthday on joined_date (2000-01-01 -> 2018-01-01) -> EXPECTED: ACCEPTED
INSERT INTO Customers (full_name, date_of_birth, email, phone, city, joined_date)
VALUES ('Boundary Adult', '2000-01-01', 'boundary.adult@example.com', '9876590003', 'Delhi', '2018-01-01');
SELECT 'B6a PASSED' AS test_outcome, customer_id, full_name, date_of_birth, joined_date
FROM Customers WHERE email = 'boundary.adult@example.com';
DELETE FROM Customers WHERE email = 'boundary.adult@example.com';

-- B6b: One day short of 18 years on joined_date (2000-01-01 -> 2017-12-31) -> ERROR EXPECTED 3819
INSERT INTO Customers (full_name, date_of_birth, email, phone, city, joined_date)
VALUES ('Boundary Minor', '2000-01-01', 'boundary.minor@example.com', '9876590004', 'Delhi', '2017-12-31');
SELECT 'B6b EXPECTED 3819 (chk_customer_age boundary)' AS test_outcome;

-- =============================================================================
-- 4. ADDITIONAL CONSISTENCY VERIFICATION (All 3 counts MUST be 0)
-- =============================================================================

SELECT COUNT(*) AS accounts_without_exactly_one_primary
FROM (
    SELECT a.account_id
    FROM Accounts a
    LEFT JOIN Account_Holders h ON a.account_id = h.account_id
    GROUP BY a.account_id
    HAVING SUM(CASE WHEN h.holder_role = 'Primary' THEN 1 ELSE 0 END) <> 1
) t1;

SELECT COUNT(*) AS accounts_without_holder
FROM Accounts a
WHERE NOT EXISTS (
    SELECT 1
    FROM Account_Holders h
    WHERE h.account_id = a.account_id
);

SELECT COUNT(*) AS mismatched_balances
FROM (
    SELECT a.account_id
    FROM Accounts a
    LEFT JOIN Account_Activity act
      ON a.account_id = act.account_id
     AND act.activity_status = 'Posted'
    GROUP BY a.account_id, a.balance
    HAVING a.balance <> COALESCE(SUM(
        CASE
            WHEN act.activity_type IN ('Deposit', 'Interest') THEN act.amount
            WHEN act.activity_type IN ('Withdrawal', 'Fee') THEN -act.amount
            ELSE 0.00
        END
    ), 0.00)
) t2;
