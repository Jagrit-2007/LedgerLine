-- =============================================================================
-- LedgerLine - Banking & Account Management System
-- Script 02: Executable SQL Tasks (UC 3 through UC 60)
-- Platform : MySQL 8.0 (8.0.31+ required for INTERSECT and EXCEPT)
-- Note     : Run Script 01 first on a fresh database. This script is NOT
--            idempotent (UC 14-16 alter Customers, UC 19/20/52 mutate data).
--            Execute with --force in mysql CLI (or Stop on Errors OFF in
--            Workbench) because negative tests raise expected SQL errors.
-- =============================================================================

USE LedgerLine;

-- UC 3: Schema vs instance (first 4 accounts by account_id)
SELECT account_id, account_number, branch_id, account_type, opening_date, balance, account_status
FROM Accounts
ORDER BY account_id
LIMIT 4;

-- UC 4: Metadata inspection via INFORMATION_SCHEMA
SELECT column_name, data_type, is_nullable, column_default
FROM INFORMATION_SCHEMA.COLUMNS
WHERE table_schema = 'LedgerLine'
  AND table_name = 'Accounts'
ORDER BY ordinal_position;

SELECT table_name, engine, table_rows, table_collation
FROM INFORMATION_SCHEMA.TABLES
WHERE table_schema = 'LedgerLine'
ORDER BY table_name;

-- UC 9: Domains, tuples and relations (sample Posted Deposit and Rejected row)
(SELECT * FROM Account_Activity
 WHERE activity_type = 'Deposit' AND activity_status = 'Posted'
 ORDER BY activity_id
 LIMIT 1)
UNION ALL
(SELECT * FROM Account_Activity
 WHERE activity_status = 'Rejected'
 ORDER BY activity_id
 LIMIT 1);

-- UC 11: Relational algebra selection and projection
-- (a) σ account_status='Active' ∧ account_type='Savings' ∧ balance>100000 (Accounts)
SELECT *
FROM Accounts
WHERE account_status = 'Active'
  AND account_type = 'Savings'
  AND balance > 100000.00
ORDER BY account_id;

-- (b) π account_number, balance (σ account_status='Active' ∧ account_type='Savings' ∧ balance>100000 (Accounts))
SELECT account_number, balance
FROM Accounts
WHERE account_status = 'Active'
  AND account_type = 'Savings'
  AND balance > 100000.00
ORDER BY account_number;

-- (c) π city (Customers)
SELECT DISTINCT city
FROM Customers
ORDER BY city;

-- UC 12: Relational algebra set operations (requires MySQL 8.0.31+)
-- A = π branch_id (σ account_type='Savings' (Accounts))
-- B = π branch_id (σ account_type='Current' (Accounts))
-- UNION: A ∪ B
SELECT branch_id FROM Accounts WHERE account_type = 'Savings'
UNION
SELECT branch_id FROM Accounts WHERE account_type = 'Current'
ORDER BY branch_id;

-- INTERSECT: A ∩ B
SELECT branch_id FROM Accounts WHERE account_type = 'Savings'
INTERSECT
SELECT branch_id FROM Accounts WHERE account_type = 'Current'
ORDER BY branch_id;

-- EXCEPT: A - B
SELECT branch_id FROM Accounts WHERE account_type = 'Savings'
EXCEPT
SELECT branch_id FROM Accounts WHERE account_type = 'Current'
ORDER BY branch_id;

-- UC 13: DDL verification (CREATE statements are in Script 01)
SHOW TABLES;

-- UC 14: DDL ALTER TABLE ADD COLUMN and CHECK constraint
ALTER TABLE Customers
    ADD COLUMN preferred_contact VARCHAR(10) NOT NULL DEFAULT 'Email',
    ADD CONSTRAINT chk_preferred_contact CHECK (preferred_contact IN ('Email','Phone','SMS'));

SELECT customer_id, full_name, preferred_contact
FROM Customers
ORDER BY customer_id
LIMIT 5;

SELECT preferred_contact, COUNT(*) AS customer_count
FROM Customers
GROUP BY preferred_contact;

-- UC 15: DDL ALTER TABLE MODIFY column and ADD CHECK constraint
ALTER TABLE Account_Activity
    MODIFY remarks VARCHAR(250) NULL;

ALTER TABLE Customers
    ADD CONSTRAINT chk_customer_phone_len CHECK (CHAR_LENGTH(phone) >= 10);

SELECT column_name, column_type, is_nullable
FROM INFORMATION_SCHEMA.COLUMNS
WHERE table_schema = 'LedgerLine'
  AND table_name = 'Account_Activity'
  AND column_name = 'remarks';

SELECT constraint_name, check_clause
FROM INFORMATION_SCHEMA.CHECK_CONSTRAINTS
WHERE constraint_schema = 'LedgerLine'
  AND constraint_name IN ('chk_preferred_contact', 'chk_customer_phone_len')
ORDER BY constraint_name;

-- UC 16: DDL ALTER TABLE DROP CHECK and DROP COLUMN
ALTER TABLE Customers
    DROP CHECK chk_preferred_contact,
    DROP CHECK chk_customer_phone_len,
    DROP COLUMN preferred_contact;

SELECT COUNT(*) AS preferred_contact_col_count
FROM INFORMATION_SCHEMA.COLUMNS
WHERE table_schema = 'LedgerLine'
  AND table_name = 'Customers'
  AND column_name = 'preferred_contact';

-- UC 17: Practice table copy and referential integrity on DROP TABLE
CREATE TABLE Branch_Practice AS
SELECT * FROM Branches;

SELECT * FROM Branch_Practice ORDER BY branch_id;

DROP TABLE Branch_Practice;

-- Correct drop order if tearing down the full schema:
-- Account_Activity, Account_Holders, Accounts, Customers, Branches
-- ERROR EXPECTED 3730
DROP TABLE Branches;

-- UC 18: Initial row counts and invalid FK INSERT failure
SELECT 'Branches' AS table_name, COUNT(*) AS row_count FROM Branches
UNION ALL SELECT 'Customers', COUNT(*) FROM Customers
UNION ALL SELECT 'Accounts', COUNT(*) FROM Accounts
UNION ALL SELECT 'Account_Holders', COUNT(*) FROM Account_Holders
UNION ALL SELECT 'Account_Activity', COUNT(*) FROM Account_Activity;

-- ERROR EXPECTED 1452
INSERT INTO Accounts (account_number, branch_id, account_type, opening_date)
VALUES ('LL10000099', 999, 'Savings', CURDATE());

-- UC 19: Recording a Posted deposit and updating balance explicitly (BR-12, BR-13)
SELECT account_number, balance AS balance_before
FROM Accounts
WHERE account_number = 'LL10000001';

INSERT INTO Account_Activity (
    account_id, activity_type, amount, activity_datetime,
    reference_code, channel, activity_status, remarks
)
SELECT account_id, 'Deposit', 15000.00, NOW(),
       'TXN-DEP-0001', 'Branch', 'Posted', 'Cash deposit at counter'
FROM Accounts
WHERE account_number = 'LL10000001'
  AND account_status = 'Active';

UPDATE Accounts
SET balance = balance + 15000.00
WHERE account_number = 'LL10000001';

SELECT account_number, balance AS balance_after
FROM Accounts
WHERE account_number = 'LL10000001';

-- UC 20: Updating customer contact details and closing an account (BR-11)
SELECT customer_id, full_name, phone, city
FROM Customers
WHERE customer_id = 5;

UPDATE Customers
SET phone = '9876599999', city = 'Jodhpur'
WHERE customer_id = 5;

SELECT customer_id, full_name, phone, city
FROM Customers
WHERE customer_id = 5;

UPDATE Accounts
SET account_status = 'Closed'
WHERE account_number = 'LL10000020';

SELECT a.account_number, a.account_status, a.balance,
       (SELECT COUNT(*) FROM Account_Holders h WHERE h.account_id = a.account_id) AS holder_rows,
       (SELECT COUNT(*) FROM Account_Activity act WHERE act.account_id = a.account_id) AS activity_rows
FROM Accounts a
WHERE a.account_number = 'LL10000020';

-- UC 21: Safe deletes of unreferenced rows and RESTRICT foreign key error
INSERT INTO Branches (branch_code, branch_name, city, phone, opened_date)
VALUES ('LLB99', 'Disposable Test Branch', 'Testville', '0114999999', CURDATE());

DELETE FROM Branches
WHERE branch_code = 'LLB99';

INSERT INTO Account_Activity (
    account_id, activity_type, amount, activity_datetime,
    reference_code, channel, activity_status, remarks
)
VALUES (2, 'Deposit', 100.00, NOW(), 'TXN-TEST-0001', 'Branch', 'Pending', 'Disposable test row');

DELETE FROM Account_Activity
WHERE reference_code = 'TXN-TEST-0001';

-- ERROR EXPECTED 1451
DELETE FROM Branches
WHERE branch_id = 1;

-- UC 22: Active accounts ordered by balance descending
SELECT account_id, account_number, branch_id, account_type, balance, account_status
FROM Accounts
WHERE account_status = 'Active'
ORDER BY balance DESC;

-- UC 23: Savings and Salary accounts with balance between 50000.00 and 200000.00
SELECT account_number, account_type, balance, account_status
FROM Accounts
WHERE account_type IN ('Savings', 'Salary')
  AND balance BETWEEN 50000.00 AND 200000.00
ORDER BY account_type ASC, balance DESC;

-- UC 24: Customers joined 2019-2023 in cities starting with 'C', and distinct cities
SELECT customer_id, full_name, city, joined_date
FROM Customers
WHERE joined_date BETWEEN '2019-01-01' AND '2023-12-31'
  AND city LIKE 'C%'
ORDER BY joined_date;

SELECT DISTINCT city
FROM Customers
ORDER BY city;

-- UC 25: Top 10 most recent Posted withdrawals >= 20000.00
SELECT activity_id, account_id, amount, activity_datetime, reference_code, channel
FROM Account_Activity
WHERE activity_type = 'Withdrawal'
  AND activity_status = 'Posted'
  AND amount >= 20000.00
ORDER BY activity_datetime DESC
LIMIT 10;

-- UC 26: NULL remarks or ATM channel (and demonstrating = NULL pitfall)
SELECT activity_id, account_id, activity_type, amount, activity_datetime, channel, remarks
FROM Account_Activity
WHERE remarks IS NULL
   OR channel = 'ATM'
ORDER BY activity_datetime;

SELECT activity_id, reference_code, remarks
FROM Account_Activity
WHERE remarks = NULL;

-- UC 27: Overall record counts, accounts by status, and COUNT(*) vs COUNT(remarks)
SELECT
    (SELECT COUNT(*) FROM Customers) AS customers,
    (SELECT COUNT(*) FROM Branches) AS branches,
    (SELECT COUNT(*) FROM Accounts) AS accounts,
    (SELECT COUNT(*) FROM Account_Activity) AS activity_records;

SELECT account_status, COUNT(*) AS account_count
FROM Accounts
GROUP BY account_status
ORDER BY FIELD(account_status, 'Active', 'Dormant', 'Closed');

SELECT COUNT(*) AS total_rows,
       COUNT(remarks) AS non_null_remarks
FROM Account_Activity;

-- UC 28: Account balance statistics by account type
SELECT account_type,
       COUNT(*) AS account_count,
       SUM(balance) AS total_balance,
       ROUND(AVG(balance), 2) AS avg_balance,
       MIN(balance) AS min_balance,
       MAX(balance) AS max_balance
FROM Accounts
GROUP BY account_type
ORDER BY total_balance DESC;

-- UC 29: Activity breakdown by type and status
SELECT activity_type,
       activity_status,
       COUNT(*) AS record_count,
       SUM(amount) AS total_amount
FROM Account_Activity
GROUP BY activity_type, activity_status
ORDER BY activity_type, activity_status;

-- UC 30: Monthly Posted deposits in 2026
SELECT DATE_FORMAT(activity_datetime, '%Y-%m') AS deposit_month,
       COUNT(*) AS deposit_count,
       SUM(amount) AS total_deposited
FROM Account_Activity
WHERE activity_type = 'Deposit'
  AND activity_status = 'Posted'
  AND YEAR(activity_datetime) = 2026
GROUP BY DATE_FORMAT(activity_datetime, '%Y-%m')
ORDER BY deposit_month;

-- UC 31: Active accounts per branch with HAVING filter
SELECT b.branch_id,
       b.branch_name,
       COUNT(*) AS active_accounts,
       SUM(a.balance) AS total_active_balance
FROM Accounts a
JOIN Branches b ON a.branch_id = b.branch_id
WHERE a.account_status = 'Active'
GROUP BY b.branch_id, b.branch_name
HAVING COUNT(*) > 3
   AND SUM(a.balance) > 500000.00
ORDER BY total_active_balance DESC;

-- UC 32: Posted activity summary per account with HAVING filter
SELECT account_id,
       COUNT(*) AS posted_count,
       ROUND(AVG(amount), 2) AS avg_amount,
       MIN(amount) AS min_amount,
       MAX(amount) AS max_amount
FROM Account_Activity
WHERE activity_status = 'Posted'
GROUP BY account_id
HAVING COUNT(*) >= 3
   AND AVG(amount) > 5000.00
ORDER BY avg_amount DESC;

-- UC 33: Multi-table INNER JOIN across Accounts, Branches, Account_Holders, Customers
SELECT a.account_number,
       a.account_type,
       a.balance,
       b.branch_name,
       c.full_name,
       h.holder_role
FROM Accounts a
INNER JOIN Branches b ON a.branch_id = b.branch_id
INNER JOIN Account_Holders h ON a.account_id = h.account_id
INNER JOIN Customers c ON h.customer_id = c.customer_id
ORDER BY a.account_number, h.holder_role;

-- UC 34: Posted activity in the last 30 days with account and branch
SELECT act.reference_code,
       a.account_number,
       b.branch_name,
       act.activity_type,
       act.amount,
       act.channel,
       act.activity_datetime
FROM Account_Activity act
INNER JOIN Accounts a ON act.account_id = a.account_id
INNER JOIN Branches b ON a.branch_id = b.branch_id
WHERE act.activity_status = 'Posted'
  AND act.activity_datetime >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
ORDER BY act.activity_datetime DESC;

-- UC 35: Customers with no account (LEFT JOIN)
SELECT c.customer_id, c.full_name, c.city, c.joined_date
FROM Customers c
LEFT JOIN Account_Holders h ON c.customer_id = h.customer_id
WHERE h.account_id IS NULL
ORDER BY c.customer_id;

-- UC 36: Accounts with no activity (INNER JOIN Branches + LEFT JOIN Account_Activity)
SELECT a.account_id, a.account_number, a.account_type, b.branch_name, a.opening_date, a.account_status
FROM Accounts a
INNER JOIN Branches b ON a.branch_id = b.branch_id
LEFT JOIN Account_Activity act ON a.account_id = act.account_id
WHERE act.activity_id IS NULL
ORDER BY a.account_id;

-- UC 37: Branch account count and total balance (RIGHT JOIN vs equivalent LEFT JOIN)
SELECT b.branch_id,
       b.branch_name,
       COUNT(a.account_id) AS account_count,
       COALESCE(SUM(a.balance), 0.00) AS total_balance
FROM Accounts a
RIGHT JOIN Branches b ON a.branch_id = b.branch_id
GROUP BY b.branch_id, b.branch_name
ORDER BY b.branch_id;

SELECT b.branch_id,
       b.branch_name,
       COUNT(a.account_id) AS account_count,
       COALESCE(SUM(a.balance), 0.00) AS total_balance
FROM Branches b
LEFT JOIN Accounts a ON b.branch_id = a.branch_id
GROUP BY b.branch_id, b.branch_name
ORDER BY b.branch_id;

-- UC 38: FULL OUTER JOIN equivalent (Branches LEFT JOIN Accounts UNION RIGHT JOIN)
SELECT b.branch_code, b.branch_name, a.account_number, a.account_type, a.balance
FROM Branches b
LEFT JOIN Accounts a ON b.branch_id = a.branch_id
UNION
SELECT b.branch_code, b.branch_name, a.account_number, a.account_type, a.balance
FROM Branches b
RIGHT JOIN Accounts a ON b.branch_id = a.branch_id
ORDER BY branch_name, account_number;

-- UC 39: Accounts with balance above the Active-account average
SELECT account_number, account_type, account_status, balance
FROM Accounts
WHERE balance > (
    SELECT AVG(balance)
    FROM Accounts
    WHERE account_status = 'Active'
)
ORDER BY balance DESC;

-- UC 40: Customers who hold vs do not hold a Savings account (IN / NOT IN)
SELECT customer_id, full_name, city
FROM Customers
WHERE customer_id IN (
    SELECT h.customer_id
    FROM Account_Holders h
    JOIN Accounts a ON h.account_id = a.account_id
    WHERE a.account_type = 'Savings'
)
ORDER BY customer_id;

SELECT customer_id, full_name, city
FROM Customers
WHERE customer_id NOT IN (
    SELECT h.customer_id
    FROM Account_Holders h
    JOIN Accounts a ON h.account_id = a.account_id
    WHERE a.account_type = 'Savings'
)
ORDER BY customer_id;

-- UC 41: EXISTS (Posted withdrawal >= 50000.00) and NOT EXISTS (any Deposit)
SELECT a.account_id, a.account_number, a.account_type, a.balance
FROM Accounts a
WHERE EXISTS (
    SELECT 1
    FROM Account_Activity act
    WHERE act.account_id = a.account_id
      AND act.activity_type = 'Withdrawal'
      AND act.activity_status = 'Posted'
      AND act.amount >= 50000.00
)
ORDER BY a.account_id;

SELECT a.account_id, a.account_number, a.account_type, a.balance
FROM Accounts a
WHERE NOT EXISTS (
    SELECT 1
    FROM Account_Activity act
    WHERE act.account_id = a.account_id
      AND act.activity_type = 'Deposit'
)
ORDER BY a.account_id;

-- UC 42: ALL and ANY subqueries
-- (a) Active accounts exceeding every Dormant balance
SELECT account_number, account_type, balance
FROM Accounts
WHERE account_status = 'Active'
  AND balance > ALL (
      SELECT balance
      FROM Accounts
      WHERE account_status = 'Dormant'
  )
ORDER BY balance DESC;

-- (b) Accounts exceeding at least one Closed balance
SELECT account_number, account_type, account_status, balance
FROM Accounts
WHERE balance > ANY (
    SELECT balance
    FROM Accounts
    WHERE account_status = 'Closed'
)
ORDER BY balance DESC;

-- UC 43: Correlated subquery (accounts above their own branch's average balance)
SELECT a.account_number,
       a.branch_id,
       a.balance,
       (SELECT ROUND(AVG(a2.balance), 2)
        FROM Accounts a2
        WHERE a2.branch_id = a.branch_id) AS branch_avg
FROM Accounts a
WHERE a.balance > (
    SELECT AVG(a2.balance)
    FROM Accounts a2
    WHERE a2.branch_id = a.branch_id
)
ORDER BY a.branch_id, a.balance DESC;

-- UC 44: UNION vs UNION ALL of branch and customer cities
SELECT city FROM Branches
UNION
SELECT city FROM Customers
ORDER BY city;

SELECT
    (SELECT COUNT(*) FROM (SELECT city FROM Branches UNION SELECT city FROM Customers) u) AS union_distinct_count,
    (SELECT COUNT(*) FROM (SELECT city FROM Branches UNION ALL SELECT city FROM Customers) ua) AS union_all_count;

-- UC 45: Set intersection (JOIN-form DISTINCT and native INTERSECT)
SELECT DISTINCT b.city
FROM Branches b
INNER JOIN Customers c ON b.city = c.city
ORDER BY b.city;

SELECT city FROM Branches
INTERSECT
SELECT city FROM Customers
ORDER BY city;

-- UC 46: Set difference (NOT EXISTS and native EXCEPT; MINUS is the Oracle name of EXCEPT)
SELECT DISTINCT c.city
FROM Customers c
WHERE NOT EXISTS (
    SELECT 1
    FROM Branches b
    WHERE b.city = c.city
)
ORDER BY c.city;

SELECT city FROM Customers
EXCEPT
SELECT city FROM Branches
ORDER BY city;

-- UC 47: Database security (teller user, GRANT and REVOKE)
DROP USER IF EXISTS 'll_teller'@'localhost';
CREATE USER 'll_teller'@'localhost' IDENTIFIED BY 'Teller@123';

GRANT SELECT ON LedgerLine.Branches TO 'll_teller'@'localhost';
GRANT SELECT ON LedgerLine.Accounts TO 'll_teller'@'localhost';
GRANT SELECT, INSERT ON LedgerLine.Account_Activity TO 'll_teller'@'localhost';
SHOW GRANTS FOR 'll_teller'@'localhost';

REVOKE INSERT ON LedgerLine.Account_Activity FROM 'll_teller'@'localhost';
SHOW GRANTS FOR 'll_teller'@'localhost';

-- UC 48: View vw_account_summary
CREATE OR REPLACE VIEW vw_account_summary AS
SELECT a.account_number,
       a.account_type,
       a.account_status,
       a.balance,
       b.branch_name,
       b.city AS branch_city,
       c.full_name AS primary_holder
FROM Accounts a
JOIN Branches b ON a.branch_id = b.branch_id
JOIN Account_Holders h ON h.account_id = a.account_id AND h.holder_role = 'Primary'
JOIN Customers c ON h.customer_id = c.customer_id;

SELECT account_number, primary_holder, balance
FROM vw_account_summary
WHERE account_status = 'Active'
  AND branch_city = 'Delhi'
ORDER BY balance DESC;

-- UC 49: View vw_branch_summary (top 3 by total_balance)
CREATE OR REPLACE VIEW vw_branch_summary AS
SELECT b.branch_id,
       b.branch_name,
       COUNT(a.account_id) AS account_count,
       COALESCE(SUM(a.balance), 0.00) AS total_balance,
       ROUND(COALESCE(AVG(a.balance), 0.00), 2) AS avg_balance
FROM Branches b
LEFT JOIN Accounts a ON b.branch_id = a.branch_id
GROUP BY b.branch_id, b.branch_name;

SELECT *
FROM vw_branch_summary
ORDER BY total_balance DESC
LIMIT 3;

-- UC 50: View vw_recent_activity (Posted activity in last 30 days)
CREATE OR REPLACE VIEW vw_recent_activity AS
SELECT act.reference_code,
       a.account_number,
       b.branch_name,
       act.activity_type,
       act.amount,
       act.activity_datetime
FROM Account_Activity act
JOIN Accounts a ON act.account_id = a.account_id
JOIN Branches b ON a.branch_id = b.branch_id
WHERE act.activity_status = 'Posted'
  AND act.activity_datetime >= DATE_SUB(CURDATE(), INTERVAL 30 DAY);

SELECT *
FROM vw_recent_activity
ORDER BY activity_datetime DESC;

SELECT activity_type,
       COUNT(*) AS record_count,
       SUM(amount) AS total_amount
FROM vw_recent_activity
GROUP BY activity_type
ORDER BY activity_type;

-- UC 51: Updating view vw_branch_summary with min, max and dormant counts
CREATE OR REPLACE VIEW vw_branch_summary AS
SELECT b.branch_id,
       b.branch_name,
       COUNT(a.account_id) AS account_count,
       COALESCE(SUM(a.balance), 0.00) AS total_balance,
       ROUND(COALESCE(AVG(a.balance), 0.00), 2) AS avg_balance,
       COALESCE(MIN(a.balance), 0.00) AS min_balance,
       COALESCE(MAX(a.balance), 0.00) AS max_balance,
       COALESCE(SUM(a.account_status = 'Dormant'), 0) AS dormant_accounts
FROM Branches b
LEFT JOIN Accounts a ON b.branch_id = a.branch_id
GROUP BY b.branch_id, b.branch_name;

SELECT *
FROM vw_branch_summary
ORDER BY branch_id;

SHOW CREATE VIEW vw_branch_summary;

-- UC 52: Updatable view with WITH CHECK OPTION
CREATE OR REPLACE VIEW vw_active_customers AS
SELECT customer_id, full_name, email, city, customer_status
FROM Customers
WHERE customer_status = 'Active'
WITH CHECK OPTION;

UPDATE vw_active_customers
SET city = 'Noida'
WHERE customer_id = 1;

SELECT customer_id, full_name, city, customer_status
FROM vw_active_customers
WHERE customer_id = 1;

-- ERROR EXPECTED 1369
UPDATE vw_active_customers
SET customer_status = 'Inactive'
WHERE customer_id = 1;

DROP VIEW vw_active_customers;

-- UC 47 (continued): Least privilege grants for ll_manager (views only) and ll_auditor (5 base tables)
DROP USER IF EXISTS 'll_manager'@'localhost';
CREATE USER 'll_manager'@'localhost' IDENTIFIED BY 'Manager@123';
GRANT SELECT ON LedgerLine.vw_account_summary TO 'll_manager'@'localhost';
GRANT SELECT ON LedgerLine.vw_branch_summary TO 'll_manager'@'localhost';
GRANT SELECT ON LedgerLine.vw_recent_activity TO 'll_manager'@'localhost';
SHOW GRANTS FOR 'll_manager'@'localhost';

DROP USER IF EXISTS 'll_auditor'@'localhost';
CREATE USER 'll_auditor'@'localhost' IDENTIFIED BY 'Auditor@123';
GRANT SELECT ON LedgerLine.Branches TO 'll_auditor'@'localhost';
GRANT SELECT ON LedgerLine.Customers TO 'll_auditor'@'localhost';
GRANT SELECT ON LedgerLine.Accounts TO 'll_auditor'@'localhost';
GRANT SELECT ON LedgerLine.Account_Holders TO 'll_auditor'@'localhost';
GRANT SELECT ON LedgerLine.Account_Activity TO 'll_auditor'@'localhost';
SHOW GRANTS FOR 'll_auditor'@'localhost';

-- UC 55: 1NF verification query (separate rows for joint holders of LL10000003)
SELECT a.account_number, c.full_name, c.phone, h.holder_role
FROM Accounts a
JOIN Account_Holders h ON a.account_id = h.account_id
JOIN Customers c ON h.customer_id = c.customer_id
WHERE a.account_number = 'LL10000003'
ORDER BY h.holder_role;

-- UC 58: Lossless vs lossy join demonstration
SELECT COUNT(*) AS accounts_count FROM Accounts;

SELECT COUNT(*) AS lossy_self_join_rows
FROM (SELECT account_id, branch_id FROM Accounts) a1
JOIN (SELECT account_number, branch_id FROM Accounts) a2
  ON a1.branch_id = a2.branch_id;

SELECT COUNT(*) AS lossless_accounts_branches_rows
FROM Accounts a
JOIN Branches b ON a.branch_id = b.branch_id;

-- UC 60: BCNF verification query (branches exist independently of accounts)
SELECT branch_id, branch_name, city
FROM Branches
ORDER BY branch_id;

SELECT COUNT(*) AS branch1_accounts
FROM Accounts
WHERE branch_id = 1;
