-- =============================================================================
-- LEDGERLINE - BANKING & ACCOUNT MANAGEMENT SYSTEM
-- COMPLETE INTEGRATED DATABASE IMPLEMENTATION (MASTER SQL SCRIPT)
-- =============================================================================
-- Official File    : LedgerLine_Complete_Database.sql
-- Course           : Database Management System (Semester-III, Batch 2025)
-- Institution      : Department of CSE, Chitkara University Institute of
--                    Engineering & Technology, Chitkara University, Punjab
-- Group / PID      : Group G13 | PID 15
-- Team Members     : Jagrit Bansal   (2510990231)
--                    MD Kamran       (2510990969)
--                    Deepali Goyal   (2510991063)
--                    Tripti          (2510990040)
-- Supervisor       : Mr. Anmol Saxena
-- Database Name    : LedgerLine
-- Minimum Platform : MySQL 8.0.31 or later (required for INTERSECT and EXCEPT)
--                    Verified on MySQL 8.4.13; no 8.4-only features are used.
-- Storage Engine   : InnoDB | Character Set: utf8mb4 | Collation: utf8mb4_unicode_ci
-- =============================================================================
--
-- EXECUTION INSTRUCTIONS:
--   1. MySQL Workbench:
--      Connect as root/DBA -> File -> Open SQL Script -> select
--      LedgerLine_Complete_Database.sql -> Execute (Lightning Bolt icon).
--      NOTE: Expected negative constraint tests are handled safely inside a
--      controlled stored-procedure harness using CONTINUE HANDLER and
--      GET DIAGNOSTICS, so the script executes cleanly without stopping on
--      expected errors.
--   2. MySQL CLI:
--      mysql -u root -p < LedgerLine_Complete_Database.sql
--   3. Fresh Installation & Non-Idempotency Notice:
--      This script is designed for a clean, top-to-bottom run. Sections 4-12
--      include DDL alterations and DML updates (UC14-16, UC19, UC20, UC52);
--      do not re-run Sections 4-12 standalone without resetting via Sections 1-3.
--   4. Date-Window Notice:
--      Recent-activity queries (UC25, UC34, UC50) filter relative to CURDATE(),
--      so their row timestamps reflect the date of execution.
--
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
-- WARNING ABOUT DATABASE RECREATION:
-- Executing the complete setup script may drop and recreate the existing
-- LedgerLine database. Any existing data in that database will be lost.
-- Do NOT execute Section 1 on a database containing data you wish to keep
-- without taking a backup first.
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
--
-- SECTION INDEX:
--   SECTION 0  : Header, Execution Information, Warnings & Business Rules
--   SECTION 1  : Database Creation (Explicit Reset Warning, CREATE, USE)
--   SECTION 2  : Table Creation and Database Schema (5 InnoDB Tables)
--   SECTION 3  : Sample Data Insertion (6/30/40/52/149) & Pre-DML Baseline
--                Queries (UC 3, UC 4, UC 9, UC 11)
--   SECTION 4  : DDL Operations (Error-Test Harness, UC 13 - UC 17)
--   SECTION 5  : DML Operations (UC 18 - UC 21)
--   SECTION 6  : DQL and Core SQL Queries (UC 22 - UC 32, UC 60)
--   SECTION 7  : Joins (UC 33 - UC 38, UC 55, UC 58)
--   SECTION 8  : Subqueries (UC 39 - UC 43)
--   SECTION 9  : Set Operations (UC 12, UC 44 - UC 46; MySQL 8.0.31+)
--   SECTION 10 : Database Views (UC 48 - UC 52)
--   SECTION 11 : Database Security (UC 47: Teller, Manager, Auditor)
--   SECTION 12 : Data Integrity & Validation Testing (Valid, Invalid, Boundary,
--                Consistency Checks & Helper Cleanup)
--
-- BUSINESS RULES (BR-01 TO BR-14):
--   BR-01 Every branch, customer, account and activity record has a unique system-generated identifier (AUTO_INCREMENT primary key).
--   BR-02 Account numbers are unique fictional values in the format LL followed by eight digits (e.g. LL10000001); branch codes and customer emails are also unique.
--   BR-03 Every account belongs to exactly one valid branch; the branch_id foreign key in Accounts is mandatory.
--   BR-04 Every account has at least one account holder: exactly one Primary holder and any number of Joint holders recorded in Account_Holders.
--   BR-05 A customer may hold many accounts and an account may have many customers; the pair (account_id, customer_id) is unique.
--   BR-06 Account type is Savings, Current, Salary or Fixed. Account status is Active, Dormant or Closed and defaults to Active.
--   BR-07 Balances are DECIMAL(12,2), default 0.00 and never negative (no overdraft).
--   BR-08 Activity amounts are greater than zero. Deposit and Interest increase the balance; Withdrawal and Fee decrease it.
--   BR-09 Every activity record has a unique reference code, a channel (Branch, ATM or Online) and a status (Posted, Pending or Rejected; default Posted).
--   BR-10 A withdrawal or fee must not exceed the available balance. A Rejected record is kept for audit and does not change the balance.
--   BR-11 Account closure is recorded by setting account_status to Closed. Holder and activity history is never erased; parents with children cannot be deleted (ON DELETE RESTRICT).
--   BR-12 New Posted activity is recorded only for Active accounts; the status is checked before inserting.
--   BR-13 Simplified balance model: Accounts.balance is changed by an explicit UPDATE whenever a Posted activity is recorded (NO triggers).
--   BR-14 A customer is at least 18 years old on the joined_date. All data is fictional.
-- =============================================================================


-- =============================================================================
-- SECTION 1: DATABASE CREATION
-- =============================================================================
-- RESET WARNING: The following DROP DATABASE statement permanently deletes any
-- existing LedgerLine database and all tables, views and rows inside it.
DROP DATABASE IF EXISTS LedgerLine;
CREATE DATABASE LedgerLine CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE LedgerLine;

-- Enforce strict SQL mode across the session (matches Validation Tests)
SET SESSION sql_mode = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';


-- =============================================================================
-- SECTION 2: TABLE CREATION AND DATABASE SCHEMA
-- =============================================================================
-- Created in parent-before-child dependency order:
--   1. Branches -> 2. Customers -> 3. Accounts -> 4. Account_Holders -> 5. Account_Activity

CREATE TABLE Branches (
    branch_id INT NOT NULL AUTO_INCREMENT,
    branch_code VARCHAR(10) NOT NULL,        -- e.g. LLB01
    branch_name VARCHAR(80) NOT NULL,
    city VARCHAR(50) NOT NULL,
    phone VARCHAR(20) NULL,
    opened_date DATE NOT NULL,
    CONSTRAINT pk_branches PRIMARY KEY (branch_id),
    CONSTRAINT uq_branch_code UNIQUE (branch_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Customers (
    customer_id INT NOT NULL AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    date_of_birth DATE NOT NULL,
    email VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    city VARCHAR(50) NOT NULL,
    customer_status VARCHAR(10) NOT NULL DEFAULT 'Active',
    joined_date DATE NOT NULL,
    CONSTRAINT pk_customers PRIMARY KEY (customer_id),
    CONSTRAINT uq_customer_email UNIQUE (email),
    CONSTRAINT chk_customer_status CHECK (customer_status IN ('Active','Inactive')),
    CONSTRAINT chk_customer_age CHECK (date_of_birth <= DATE_SUB(joined_date, INTERVAL 18 YEAR))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Accounts (
    account_id INT NOT NULL AUTO_INCREMENT,
    account_number VARCHAR(12) NOT NULL,
    branch_id INT NOT NULL,
    account_type VARCHAR(10) NOT NULL,
    opening_date DATE NOT NULL,
    balance DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    account_status VARCHAR(10) NOT NULL DEFAULT 'Active',
    CONSTRAINT pk_accounts PRIMARY KEY (account_id),
    CONSTRAINT uq_account_number UNIQUE (account_number),
    CONSTRAINT fk_accounts_branch FOREIGN KEY (branch_id) REFERENCES Branches(branch_id) ON DELETE RESTRICT,
    CONSTRAINT chk_account_type CHECK (account_type IN ('Savings','Current','Salary','Fixed')),
    CONSTRAINT chk_balance CHECK (balance >= 0),
    CONSTRAINT chk_account_status CHECK (account_status IN ('Active','Dormant','Closed')),
    CONSTRAINT chk_account_number_fmt CHECK (account_number REGEXP '^LL[0-9]{8}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Account_Holders (
    account_id INT NOT NULL,
    customer_id INT NOT NULL,
    holder_role VARCHAR(10) NOT NULL DEFAULT 'Primary',
    linked_date DATE NOT NULL,
    CONSTRAINT pk_account_holders PRIMARY KEY (account_id, customer_id),
    CONSTRAINT fk_holders_account FOREIGN KEY (account_id) REFERENCES Accounts(account_id) ON DELETE RESTRICT,
    CONSTRAINT fk_holders_customer FOREIGN KEY (customer_id) REFERENCES Customers(customer_id) ON DELETE RESTRICT,
    CONSTRAINT chk_holder_role CHECK (holder_role IN ('Primary','Joint'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE Account_Activity (
    activity_id INT NOT NULL AUTO_INCREMENT,
    account_id INT NOT NULL,
    activity_type VARCHAR(12) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    activity_datetime DATETIME NOT NULL,
    reference_code VARCHAR(20) NOT NULL,
    channel VARCHAR(10) NOT NULL DEFAULT 'Branch',
    activity_status VARCHAR(10) NOT NULL DEFAULT 'Posted',
    remarks VARCHAR(150) NULL,
    CONSTRAINT pk_account_activity PRIMARY KEY (activity_id),
    CONSTRAINT uq_reference_code UNIQUE (reference_code),
    CONSTRAINT fk_activity_account FOREIGN KEY (account_id) REFERENCES Accounts(account_id) ON DELETE RESTRICT,
    CONSTRAINT chk_activity_type CHECK (activity_type IN ('Deposit','Withdrawal','Fee','Interest')),
    CONSTRAINT chk_amount CHECK (amount > 0),
    CONSTRAINT chk_channel CHECK (channel IN ('Branch','ATM','Online')),
    CONSTRAINT chk_activity_status CHECK (activity_status IN ('Posted','Pending','Rejected'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- =============================================================================
-- SECTION 3: SAMPLE DATA INSERTION AND PRE-DML BASELINE INSPECTION
-- =============================================================================

-- 2.1 Branches (6 rows)
INSERT INTO Branches (branch_id, branch_code, branch_name, city, phone, opened_date) VALUES
(1, 'LLB01', 'Connaught Place Branch', 'Delhi', '0114102101', '2018-04-10'),
(2, 'LLB02', 'Bandra Branch', 'Mumbai', '0224102102', '2018-08-15'),
(3, 'LLB03', 'Sector 17 Branch', 'Chandigarh', '0172410210', '2019-01-20'),
(4, 'LLB04', 'MG Road Branch', 'Bengaluru', '0804102104', '2019-06-12'),
(5, 'LLB05', 'MI Road Branch', 'Jaipur', '0141410210', '2020-02-05'),
(6, 'LLB06', 'Park Street Branch', 'Kolkata', '0334102106', '2021-09-14');

-- 2.2 Customers (30 rows)
INSERT INTO Customers (customer_id, full_name, date_of_birth, email, phone, city, customer_status, joined_date) VALUES
(1, 'Aarav Mehta', '1992-05-14', 'aarav.mehta@example.com', '9876510101', 'Delhi', 'Active', '2020-01-15'),
(2, 'Diya Rao', '1994-08-22', 'diya.rao@example.com', '9876510202', 'Mumbai', 'Active', '2020-03-10'),
(3, 'Rohan Verma', '1991-11-03', 'rohan.verma@example.com', '9876510411', 'Chandigarh', 'Active', '2019-06-23'),
(4, 'Ananya Iyer', '1995-02-18', 'ananya.iyer@example.com', '9876510404', 'Bengaluru', 'Active', '2020-07-12'),
(5, 'Kabir Khan', '1990-09-25', 'kabir.khan@example.com', '9876510685', 'Jaipur', 'Active', '2020-11-05'),
(6, 'Meera Nair', '1989-04-12', 'meera.nair@example.com', '9876510606', 'Delhi', 'Active', '2021-01-18'),
(7, 'Manish Malhotra', '1988-07-19', 'manish.malhotra@example.com', '9876510707', 'Chandigarh', 'Active', '2021-03-20'),
(8, 'Simran Kaur', '1993-12-01', 'simran.kaur@example.com', '9876510808', 'Chandigarh', 'Active', '2021-12-10'),
(9, 'Ishita Bose', '1996-03-29', 'ishita.bose@example.com', '9876511644', 'Kolkata', 'Active', '2022-02-14'),
(10, 'Deepak Yadav', '1990-06-11', 'deepak.yadav@example.com', '9876511010', 'Lucknow', 'Active', '2022-04-08'),
(11, 'Amit Banerjee', '1987-10-05', 'amit.banerjee@example.com', '9876511111', 'Kolkata', 'Active', '2022-05-19'),
(12, 'Arjun Reddy', '1994-01-27', 'arjun.reddy@example.com', '9876511212', 'Hyderabad', 'Active', '2022-06-22'),
(13, 'Harpreet Gill', '1991-08-15', 'harpreet.gill@example.com', '9876511313', 'Ludhiana', 'Active', '2022-07-30'),
(14, 'Pooja Menon', '1995-11-09', 'pooja.menon@example.com', '9876511414', 'Bengaluru', 'Active', '2022-09-12'),
(15, 'Ritu Saxena', '1986-05-23', 'ritu.saxena@example.com', '9876511515', 'Delhi', 'Active', '2022-10-03'),
(16, 'Sanjay Patel', '1989-09-14', 'sanjay.patel@example.com', '9876511616', 'Mumbai', 'Active', '2022-11-17'),
(17, 'Faizan Ali', '1993-04-06', 'faizan.ali@example.com', '9876511717', 'Mumbai', 'Active', '2022-12-05'),
(18, 'Karan Chopra', '1992-02-28', 'karan.chopra@example.com', '9876511818', 'Delhi', 'Active', '2023-01-11'),
(19, 'Lakshmi Rao', '1990-12-16', 'lakshmi.rao@example.com', '9876511919', 'Hyderabad', 'Active', '2023-03-04'),
(20, 'Nisha Pandey', '1997-07-21', 'nisha.pandey@example.com', '9876512020', 'Patna', 'Active', '2023-06-15'),
(21, 'Vikram Joshi', '1991-03-08', 'vikram.joshi@example.com', '9876512121', 'Jaipur', 'Active', '2023-08-19'),
(22, 'Sneha Kulkarni', '1996-09-30', 'sneha.kulkarni@example.com', '9876512222', 'Pune', 'Active', '2023-09-25'),
(23, 'Tarun Sharma', '1985-01-17', 'tarun.sharma@example.com', '9876512323', 'Jaipur', 'Active', '2023-11-14'),
(24, 'Kavita Deshmukh', '1994-06-04', 'kavita.deshmukh@example.com', '9876512424', 'Pune', 'Active', '2024-01-20'),
(25, 'Nikhil Sinha', '1993-10-12', 'nikhil.sinha@example.com', '9876512525', 'Patna', 'Active', '2024-02-18'),
(26, 'Priya Malhotra', '1988-03-22', 'priya.malhotra@example.com', '9876512626', 'Ludhiana', 'Inactive', '2021-08-09'),
(27, 'Vivek Chatterjee', '1984-11-30', 'vivek.chatterjee@example.com', '9876512727', 'Kolkata', 'Inactive', '2021-10-27'),
(28, 'Zoya Sheikh', '1998-04-15', 'zoya.sheikh@example.com', '9876512828', 'Bengaluru', 'Active', '2023-02-07'),
(29, 'Gaurav Tiwari', '1996-08-20', 'gaurav.tiwari@example.com', '9876512929', 'Lucknow', 'Active', '2023-04-01'),
(30, 'Bhavna Pillai', '1997-12-09', 'bhavna.pillai@example.com', '9876513030', 'Pune', 'Active', '2023-05-24');

-- 2.3 Accounts (40 rows)
INSERT INTO Accounts (account_id, account_number, branch_id, account_type, opening_date, balance, account_status) VALUES
(1, 'LL10000001', 1, 'Savings', '2025-04-29', 295825.00, 'Active'),
(2, 'LL10000002', 2, 'Current', '2024-06-10', 173775.00, 'Active'),
(3, 'LL10000003', 3, 'Salary', '2024-08-05', 246100.00, 'Active'),
(4, 'LL10000004', 4, 'Fixed', '2024-08-12', 156000.00, 'Active'),
(5, 'LL10000005', 5, 'Savings', '2024-09-01', 321000.00, 'Active'),
(6, 'LL10000006', 1, 'Current', '2024-10-03', 110475.00, 'Active'),
(7, 'LL10000007', 2, 'Salary', '2024-10-18', 345000.00, 'Active'),
(8, 'LL10000008', 3, 'Current', '2024-11-15', 289950.00, 'Active'),
(9, 'LL10000009', 4, 'Savings', '2024-06-20', 99500.00, 'Dormant'),
(10, 'LL10000010', 5, 'Savings', '2025-04-27', 123500.00, 'Active'),
(11, 'LL10000011', 1, 'Salary', '2024-12-01', 243150.00, 'Active'),
(12, 'LL10000012', 2, 'Fixed', '2026-11-28', 0.00, 'Active'),
(13, 'LL10000013', 3, 'Savings', '2025-01-19', 249700.00, 'Active'),
(14, 'LL10000014', 4, 'Savings', '2025-02-11', 37000.00, 'Active'),
(15, 'LL10000015', 5, 'Fixed', '2025-03-04', 80000.00, 'Active'),
(16, 'LL10000016', 1, 'Fixed', '2025-03-22', 109900.00, 'Active'),
(17, 'LL10000017', 2, 'Savings', '2025-04-10', 0.00, 'Closed'),
(18, 'LL10000018', 3, 'Fixed', '2025-05-14', 276850.00, 'Active'),
(19, 'LL10000019', 4, 'Salary', '2025-06-08', 365500.00, 'Active'),
(20, 'LL10000020', 5, 'Fixed', '2025-07-01', 89500.00, 'Active'),
(21, 'LL10000021', 1, 'Savings', '2026-02-13', 316375.00, 'Active'),
(22, 'LL10000022', 2, 'Current', '2024-08-02', 33000.00, 'Dormant'),
(23, 'LL10000023', 3, 'Salary', '2024-05-25', 342500.00, 'Active'),
(24, 'LL10000024', 4, 'Current', '2025-07-19', 250000.00, 'Active'),
(25, 'LL10000025', 5, 'Savings', '2025-10-20', 251600.00, 'Active'),
(26, 'LL10000026', 1, 'Current', '2025-08-03', 298050.00, 'Active'),
(27, 'LL10000027', 2, 'Salary', '2026-11-23', 0.00, 'Active'),
(28, 'LL10000028', 3, 'Fixed', '2025-09-11', 475500.00, 'Active'),
(29, 'LL10000029', 4, 'Fixed', '2025-09-28', 118600.00, 'Active'),
(30, 'LL10000030', 5, 'Savings', '2024-11-02', 296950.00, 'Active'),
(31, 'LL10000031', 1, 'Salary', '2024-08-08', 314000.00, 'Dormant'),
(32, 'LL10000032', 2, 'Fixed', '2025-10-09', 50725.00, 'Active'),
(33, 'LL10000033', 3, 'Savings', '2025-08-25', 265000.00, 'Active'),
(34, 'LL10000034', 4, 'Current', '2025-11-12', 389000.00, 'Active'),
(35, 'LL10000035', 5, 'Salary', '2025-12-01', 434700.00, 'Active'),
(36, 'LL10000036', 1, 'Fixed', '2026-11-19', 0.00, 'Active'),
(37, 'LL10000037', 2, 'Savings', '2026-01-10', 417500.00, 'Active'),
(38, 'LL10000038', 3, 'Current', '2025-12-18', 0.00, 'Closed'),
(39, 'LL10000039', 4, 'Salary', '2026-01-25', 72200.00, 'Active'),
(40, 'LL10000040', 5, 'Salary', '2026-02-05', 215000.00, 'Active');

-- 2.4 Account_Holders (52 rows: 40 Primary + 12 Joint)
INSERT INTO Account_Holders (account_id, customer_id, holder_role, linked_date) VALUES
(1, 1, 'Primary', '2025-04-29'),
(2, 2, 'Primary', '2024-06-10'),
(3, 3, 'Primary', '2024-08-05'),
(4, 4, 'Primary', '2024-08-12'),
(5, 5, 'Primary', '2024-09-01'),
(6, 6, 'Primary', '2024-10-03'),
(7, 7, 'Primary', '2024-10-18'),
(8, 16, 'Primary', '2024-11-15'),
(9, 8, 'Primary', '2024-06-20'),
(10, 11, 'Primary', '2025-04-27'),
(11, 16, 'Primary', '2024-12-01'),
(12, 2, 'Primary', '2026-11-28'),
(13, 13, 'Primary', '2025-01-19'),
(14, 17, 'Primary', '2025-02-11'),
(15, 9, 'Primary', '2025-03-04'),
(16, 14, 'Primary', '2025-03-22'),
(17, 18, 'Primary', '2025-04-10'),
(18, 3, 'Primary', '2025-05-14'),
(19, 14, 'Primary', '2025-06-08'),
(20, 21, 'Primary', '2025-07-01'),
(21, 10, 'Primary', '2026-02-13'),
(22, 15, 'Primary', '2024-08-02'),
(23, 26, 'Primary', '2024-05-25'),
(24, 12, 'Primary', '2025-07-19'),
(25, 19, 'Primary', '2025-10-20'),
(26, 15, 'Primary', '2025-08-03'),
(27, 27, 'Primary', '2026-11-23'),
(28, 6, 'Primary', '2025-09-11'),
(29, 4, 'Primary', '2025-09-28'),
(30, 20, 'Primary', '2024-11-02'),
(31, 21, 'Primary', '2024-08-08'),
(32, 26, 'Primary', '2025-10-09'),
(33, 22, 'Primary', '2025-08-25'),
(34, 27, 'Primary', '2025-11-12'),
(35, 9, 'Primary', '2025-12-01'),
(36, 12, 'Primary', '2026-11-19'),
(37, 23, 'Primary', '2026-01-10'),
(38, 4, 'Primary', '2025-12-18'),
(39, 14, 'Primary', '2026-01-25'),
(40, 15, 'Primary', '2026-02-05'),
(3, 9, 'Joint', '2024-08-05'),
(6, 7, 'Joint', '2024-10-03'),
(5, 24, 'Joint', '2024-09-01'),
(10, 25, 'Joint', '2025-04-27'),
(2, 16, 'Joint', '2024-06-10'),
(4, 12, 'Joint', '2024-08-12'),
(7, 21, 'Joint', '2024-10-18'),
(8, 2, 'Joint', '2024-11-15'),
(11, 3, 'Joint', '2024-12-01'),
(13, 1, 'Joint', '2025-01-19'),
(26, 6, 'Joint', '2025-08-03'),
(34, 14, 'Joint', '2025-11-12');

-- 2.5 Account_Activity (149 rows; recent 30-day rows use DATE_SUB(CURDATE(), ...) so window stays fresh)
INSERT INTO Account_Activity (activity_id, account_id, activity_type, amount, activity_datetime, reference_code, channel, activity_status, remarks) VALUES
(1, 23, 'Deposit', 340000.00, '2024-05-25 16:50:00', 'TXN20240525-0001', 'Branch', 'Posted', 'Opening deposit'),
(2, 2, 'Deposit', 180000.00, '2024-06-10 11:00:00', 'TXN20240610-0002', 'Branch', 'Posted', 'Opening deposit'),
(3, 9, 'Deposit', 105000.00, '2024-06-20 12:15:00', 'TXN20240620-0003', 'Branch', 'Posted', 'Opening deposit'),
(4, 2, 'Withdrawal', 37000.00, '2024-07-30 14:20:00', 'TXN20240730-0004', 'Branch', 'Posted', 'Counter withdrawal'),
(5, 22, 'Deposit', 81000.00, '2024-08-02 11:00:00', 'TXN20240802-0005', 'Branch', 'Posted', NULL),
(6, 3, 'Deposit', 239350.00, '2024-08-05 10:40:00', 'TXN20240805-0006', 'Branch', 'Posted', NULL),
(7, 31, 'Deposit', 270000.00, '2024-08-08 10:25:00', 'TXN20240808-0007', 'Branch', 'Posted', NULL),
(8, 4, 'Deposit', 190000.00, '2024-08-12 10:50:00', 'TXN20240812-0008', 'Branch', 'Posted', NULL),
(9, 5, 'Deposit', 300000.00, '2024-09-01 11:20:00', 'TXN20240901-0009', 'Branch', 'Posted', NULL),
(10, 6, 'Deposit', 160000.00, '2024-10-03 10:10:00', 'TXN20241003-0010', 'Branch', 'Posted', NULL),
(11, 7, 'Deposit', 270000.00, '2024-10-18 11:10:00', 'TXN20241018-0011', 'Branch', 'Posted', NULL),
(12, 30, 'Deposit', 249600.00, '2024-11-02 11:15:00', 'TXN20241102-0012', 'Branch', 'Posted', NULL),
(13, 9, 'Withdrawal', 8000.00, '2024-11-05 14:45:00', 'TXN20241105-0013', 'ATM', 'Posted', 'ATM withdrawal'),
(14, 8, 'Deposit', 260000.00, '2024-11-15 10:30:00', 'TXN20241115-0014', 'Branch', 'Posted', NULL),
(15, 11, 'Deposit', 210000.00, '2024-12-01 10:00:00', 'TXN20241201-0015', 'Branch', 'Posted', NULL),
(16, 22, 'Withdrawal', 48000.00, '2024-12-10 14:30:00', 'TXN20241210-0016', 'Branch', 'Posted', NULL),
(17, 31, 'Deposit', 85000.00, '2025-01-10 11:40:00', 'TXN20250110-0017', 'Online', 'Posted', NULL),
(18, 13, 'Deposit', 330000.00, '2025-01-19 10:20:00', 'TXN20250119-0018', 'Branch', 'Posted', NULL),
(19, 22, 'Deposit', 5000.00, '2025-02-05 12:15:00', 'TXN20250205-0019', 'Online', 'Posted', NULL),
(20, 14, 'Deposit', 50000.00, '2025-02-11 10:45:00', 'TXN20250211-0020', 'Branch', 'Posted', NULL),
(21, 15, 'Deposit', 65000.00, '2025-03-04 10:15:00', 'TXN20250304-0021', 'Branch', 'Posted', NULL),
(22, 2, 'Deposit', 79775.00, '2025-03-15 12:00:00', 'TXN20250315-0022', 'Online', 'Posted', NULL),
(23, 16, 'Deposit', 196225.00, '2025-03-22 11:10:00', 'TXN20250322-0023', 'Branch', 'Posted', 'Opening fixed deposit'),
(24, 9, 'Interest', 2500.00, '2025-03-31 17:30:00', 'TXN20250331-0024', 'Online', 'Posted', 'Annual interest'),
(25, 17, 'Deposit', 325000.00, '2025-04-10 10:30:00', 'TXN20250410-0025', 'Branch', 'Posted', 'Opening deposit'),
(26, 22, 'Withdrawal', 5000.00, '2025-04-12 16:00:00', 'TXN20250412-0026', 'Branch', 'Posted', 'Branch cash withdrawal'),
(27, 10, 'Deposit', 145000.00, '2025-04-27 11:00:00', 'TXN20250427-0027', 'Branch', 'Posted', 'Opening deposit'),
(28, 1, 'Deposit', 239925.00, '2025-04-29 10:00:00', 'TXN20250429-0028', 'Branch', 'Posted', 'Opening deposit'),
(29, 18, 'Deposit', 245350.00, '2025-05-14 10:30:00', 'TXN20250514-0029', 'Branch', 'Posted', 'Opening fixed deposit'),
(30, 23, 'Deposit', 55000.00, '2025-05-20 12:00:00', 'TXN20250520-0030', 'Online', 'Posted', 'Bonus credit'),
(31, 19, 'Deposit', 380000.00, '2025-06-08 10:15:00', 'TXN20250608-0031', 'Branch', 'Posted', 'Opening salary corpus'),
(32, 31, 'Withdrawal', 41000.00, '2025-06-15 14:15:00', 'TXN20250615-0032', 'ATM', 'Posted', 'ATM withdrawal'),
(33, 20, 'Deposit', 90000.00, '2025-07-01 10:00:00', 'TXN20250701-0033', 'Branch', 'Posted', 'Opening deposit'),
(34, 24, 'Deposit', 210000.00, '2025-07-19 10:30:00', 'TXN20250719-0034', 'Branch', 'Posted', 'Opening current deposit'),
(35, 26, 'Deposit', 194850.00, '2025-08-03 10:20:00', 'TXN20250803-0035', 'Branch', 'Posted', 'Opening current deposit'),
(36, 4, 'Interest', 5000.00, '2025-08-12 17:00:00', 'TXN20250812-0036', 'Online', 'Posted', 'Annual interest payout'),
(37, 33, 'Deposit', 240000.00, '2025-08-25 10:15:00', 'TXN20250825-0037', 'Branch', 'Posted', 'Opening deposit'),
(38, 28, 'Deposit', 350000.00, '2025-09-11 11:30:00', 'TXN20250911-0038', 'Branch', 'Posted', 'Fixed term initial deposit'),
(39, 14, 'Withdrawal', 15000.00, '2025-09-14 14:20:00', 'TXN20250914-0039', 'ATM', 'Posted', 'ATM cash withdrawal'),
(40, 7, 'Deposit', 86500.00, '2025-09-15 12:40:00', 'TXN20250915-0040', 'Online', 'Posted', 'Payroll credit'),
(41, 29, 'Deposit', 149875.00, '2025-09-28 10:40:00', 'TXN20250928-0041', 'Branch', 'Posted', 'Opening fixed deposit'),
(42, 4, 'Interest', 3400.00, '2025-09-30 17:00:00', 'TXN20250930-0042', 'Online', 'Rejected', 'Duplicate accrual reversed'),
(43, 8, 'Deposit', 16500.00, '2025-10-08 10:15:00', 'TXN20251008-0043', 'Online', 'Rejected', 'Invalid cheque signature'),
(44, 32, 'Deposit', 42800.00, '2025-10-09 11:30:00', 'TXN20251009-0044', 'Branch', 'Posted', 'Opening fixed deposit'),
(45, 19, 'Withdrawal', 60000.00, '2025-10-12 13:10:00', 'TXN20251012-0045', 'ATM', 'Posted', 'Emergency cash withdrawal'),
(46, 5, 'Deposit', 75800.00, '2025-10-14 14:00:00', 'TXN20251014-0046', 'Online', 'Posted', 'Savings top-up'),
(47, 14, 'Withdrawal', 45000.00, '2025-10-15 13:20:00', 'TXN20251015-0047', 'ATM', 'Rejected', 'Insufficient funds'),
(48, 25, 'Deposit', 293600.00, '2025-10-20 11:00:00', 'TXN20251020-0048', 'Branch', 'Posted', 'Opening deposit'),
(49, 23, 'Withdrawal', 55000.00, '2025-10-25 15:10:00', 'TXN20251025-0049', 'Branch', 'Posted', 'Investment transfer'),
(50, 2, 'Withdrawal', 49875.00, '2025-11-10 15:40:00', 'TXN20251110-0050', 'Branch', 'Posted', 'Vendor payout'),
(51, 34, 'Deposit', 220000.00, '2025-11-12 10:50:00', 'TXN20251112-0051', 'Branch', 'Posted', 'Opening current balance'),
(52, 11, 'Deposit', 88150.00, '2025-11-12 13:20:00', 'TXN20251112-0052', 'Online', 'Posted', NULL),
(53, 13, 'Withdrawal', 80000.00, '2025-11-15 15:10:00', 'TXN20251115-0053', 'Branch', 'Posted', 'Family medical expense'),
(54, 5, 'Withdrawal', 56000.00, '2025-11-18 13:45:00', 'TXN20251118-0054', 'ATM', 'Posted', 'ATM cash withdrawal'),
(55, 8, 'Deposit', 85200.00, '2025-11-20 12:15:00', 'TXN20251120-0055', 'Online', 'Posted', NULL),
(56, 7, 'Withdrawal', 95000.00, '2025-11-22 16:15:00', 'TXN20251122-0056', 'Branch', 'Posted', 'Home renovation draw'),
(57, 16, 'Withdrawal', 100000.00, '2025-11-25 15:00:00', 'TXN20251125-0057', 'Branch', 'Posted', 'Term draw'),
(58, 10, 'Interest', 3000.00, '2025-11-30 17:00:00', 'TXN20251130-0058', 'Online', 'Posted', NULL),
(59, 35, 'Deposit', 315000.00, '2025-12-01 09:50:00', 'TXN20251201-0059', 'Branch', 'Posted', 'Opening deposit'),
(60, 32, 'Withdrawal', 11000.00, '2025-12-05 15:10:00', 'TXN20251205-0060', 'ATM', 'Posted', 'ATM cash withdrawal'),
(61, 6, 'Withdrawal', 49000.00, '2025-12-10 15:30:00', 'TXN20251210-0061', 'Branch', 'Posted', 'Supplier payment'),
(62, 1, 'Withdrawal', 47000.00, '2025-12-12 14:30:00', 'TXN20251212-0062', 'ATM', 'Posted', 'ATM cash withdrawal'),
(63, 8, 'Withdrawal', 55000.00, '2025-12-14 16:00:00', 'TXN20251214-0063', 'Branch', 'Posted', 'Equipment purchase'),
(64, 15, 'Withdrawal', 35000.00, '2025-12-15 16:10:00', 'TXN20251215-0064', 'Branch', 'Posted', 'Partial withdrawal'),
(65, 11, 'Withdrawal', 55000.00, '2025-12-16 15:10:00', 'TXN20251216-0065', 'Branch', 'Posted', 'Travel settlement'),
(66, 38, 'Deposit', 250000.00, '2025-12-18 10:45:00', 'TXN20251218-0066', 'Branch', 'Posted', 'Opening business deposit'),
(67, 3, 'Fee', 400.00, '2025-12-20 18:00:00', 'TXN20251220-0067', 'Online', 'Posted', NULL),
(68, 2, 'Fee', 325.00, '2025-12-22 18:00:00', 'TXN20251222-0068', 'Online', 'Posted', 'Cheque book charge'),
(69, 13, 'Fee', 300.00, '2025-12-28 18:00:00', 'TXN20251228-0069', 'Online', 'Posted', 'Annual account fee'),
(70, 16, 'Interest', 3400.00, '2025-12-31 17:00:00', 'TXN20251231-0070', 'Online', 'Rejected', 'Adjustment rejected'),
(71, 5, 'Interest', 1200.00, '2025-12-31 17:15:00', 'TXN20251231-0071', 'Online', 'Posted', NULL),
(72, 2, 'Interest', 1200.00, '2025-12-31 17:30:00', 'TXN20251231-0072', 'Online', 'Posted', NULL),
(73, 33, 'Deposit', 95500.00, '2026-01-06 14:45:00', 'TXN20260106-0073', 'Online', 'Rejected', 'Returned by system'),
(74, 1, 'Deposit', 100000.00, '2026-01-12 11:15:00', 'TXN20260112-0074', 'Online', 'Posted', 'Savings transfer'),
(75, 32, 'Deposit', 16300.00, '2026-01-20 12:45:00', 'TXN20260120-0075', 'Online', 'Posted', NULL),
(76, 39, 'Deposit', 72200.00, '2026-01-25 10:30:00', 'TXN20260125-0076', 'Branch', 'Posted', 'Opening salary deposit'),
(77, 37, 'Deposit', 390000.00, '2026-02-03 11:00:00', 'TXN20260203-0077', 'Branch', 'Posted', 'Initial lump sum deposit'),
(78, 20, 'Deposit', 6500.00, '2026-02-10 11:45:00', 'TXN20260210-0078', 'Online', 'Posted', NULL),
(79, 21, 'Deposit', 60000.00, '2026-02-13 10:15:00', 'TXN20260213-0079', 'Branch', 'Posted', 'Opening savings deposit'),
(80, 28, 'Deposit', 81000.00, '2026-02-19 10:25:00', 'TXN20260219-0080', 'Branch', 'Posted', 'Top-up deposit'),
(81, 14, 'Deposit', 1000.00, '2026-03-10 11:30:00', 'TXN20260310-0081', 'Online', 'Posted', 'Small top-up'),
(82, 19, 'Deposit', 45500.00, '2026-03-14 11:45:00', 'TXN20260314-0082', 'Online', 'Posted', 'Monthly payroll credit'),
(83, 29, 'Deposit', 1000.00, '2026-03-22 12:10:00', 'TXN20260322-0083', 'Online', 'Posted', NULL),
(84, 37, 'Withdrawal', 60000.00, '2026-04-12 14:00:00', 'TXN20260412-0084', 'Online', 'Posted', 'Property advance'),
(85, 18, 'Deposit', 53000.00, '2026-04-17 12:00:00', 'TXN20260417-0085', 'Online', 'Posted', 'Additional capital'),
(86, 21, 'Deposit', 199000.00, '2026-05-12 13:00:00', 'TXN20260512-0086', 'Online', 'Posted', 'Property sale proceeds'),
(87, 37, 'Deposit', 87500.00, '2026-05-18 15:20:00', 'TXN20260518-0087', 'Online', 'Posted', 'Bonus transfer'),
(88, 35, 'Deposit', 117500.00, '2026-05-22 11:30:00', 'TXN20260522-0088', 'Online', 'Posted', 'Annual performance bonus'),
(89, 38, 'Deposit', 58000.00, '2026-06-11 12:20:00', 'TXN20260611-0089', 'Online', 'Posted', 'Client settlement'),
(90, 26, 'Deposit', 159500.00, '2026-06-18 11:50:00', 'TXN20260618-0090', 'Online', 'Posted', 'Retainer receipt'),
(91, 25, 'Withdrawal', 94000.00, '2026-06-22 14:20:00', 'TXN20260622-0091', 'Branch', 'Posted', 'Vehicle purchase'),
(92, 14, 'Interest', 1000.00, '2026-06-25 17:00:00', 'TXN20260625-0092', 'Online', 'Posted', NULL),
(93, 23, 'Interest', 2500.00, '2026-06-30 17:30:00', 'TXN20260630-0093', 'Online', 'Posted', 'Half-yearly interest'),
(94, 1, 'Fee', 300.00, '2026-06-30 18:00:00', 'TXN20260630-0094', 'Online', 'Posted', 'Annual maintenance fee'),
(95, 34, 'Deposit', 160500.00, '2026-07-04 12:30:00', 'TXN20260704-0095', 'Online', 'Posted', 'Trade receipt'),
(96, 28, 'Deposit', 44500.00, '2026-07-08 14:05:00', 'TXN20260708-0096', 'Online', 'Posted', 'Additional fixed tranche'),
(97, 6, 'Fee', 575.00, '2026-07-10 18:00:00', 'TXN20260710-0097', 'Online', 'Pending', 'Pending maintenance charge'),
(98, 29, 'Withdrawal', 33000.00, '2026-07-12 14:00:00', 'TXN20260712-0098', 'Branch', 'Posted', 'Partial withdrawal'),
(99, 21, 'Deposit', 112000.00, '2026-07-15 11:20:00', 'TXN20260715-0099', 'Branch', 'Posted', NULL),
(100, 24, 'Deposit', 128000.00, '2026-07-20 13:15:00', 'TXN20260720-0100', 'Online', 'Posted', 'Client settlement'),
(101, 8, 'Fee', 250.00, '2026-07-31 18:00:00', 'TXN20260731-0101', 'Online', 'Posted', NULL),
(102, 30, 'Deposit', 96350.00, '2026-08-05 13:30:00', 'TXN20260805-0102', 'Online', 'Posted', 'Savings credit'),
(103, 20, 'Withdrawal', 25000.00, '2026-08-10 14:00:00', 'TXN20260810-0103', 'ATM', 'Rejected', 'Daily ATM limit exceeded'),
(104, 33, 'Deposit', 65000.00, '2026-08-14 11:20:00', 'TXN20260814-0104', 'Online', 'Posted', 'Transfer received'),
(105, 16, 'Fee', 325.00, '2026-08-15 18:00:00', 'TXN20260815-0105', 'Online', 'Posted', NULL),
(106, 3, 'Deposit', 40650.00, '2026-08-18 11:25:00', 'TXN20260818-0106', 'Online', 'Posted', 'Arrears credit'),
(107, 26, 'Withdrawal', 56000.00, '2026-08-22 16:30:00', 'TXN20260822-0107', 'Branch', 'Posted', 'Vendor payment'),
(108, 32, 'Interest', 3050.00, '2026-08-30 17:00:00', 'TXN20260830-0108', 'Online', 'Posted', 'Interest payout'),
(109, 33, 'Interest', 4000.00, '2026-09-01 17:00:00', 'TXN20260901-0109', 'Online', 'Posted', NULL),
(110, 40, 'Deposit', 128000.00, '2026-09-05 11:00:00', 'TXN20260905-0110', 'Branch', 'Posted', 'Salary bonus deposit'),
(111, 33, 'Withdrawal', 44000.00, '2026-09-08 12:15:00', 'TXN20260908-0111', 'ATM', 'Posted', 'ATM cash withdrawal'),
(112, 21, 'Withdrawal', 54625.00, '2026-09-10 15:40:00', 'TXN20260910-0112', 'Branch', 'Posted', 'Counter withdrawal'),
(113, 39, 'Deposit', 15000.00, '2026-09-12 11:40:00', 'TXN20260912-0113', 'Online', 'Posted', NULL),
(114, 32, 'Withdrawal', 60000.00, '2026-09-14 15:30:00', 'TXN20260914-0114', 'Branch', 'Rejected', 'Insufficient balance'),
(115, 24, 'Withdrawal', 82000.00, '2026-09-18 15:00:00', 'TXN20260918-0115', 'Branch', 'Posted', 'Counter withdrawal'),
(116, 34, 'Withdrawal', 53000.00, '2026-09-20 14:45:00', 'TXN20260920-0116', 'Branch', 'Posted', 'Vendor payout'),
(117, 24, 'Fee', 600.00, '2026-09-22 18:00:00', 'TXN20260922-0117', 'Online', 'Pending', 'Pending wire fee'),
(118, 25, 'Interest', 2000.00, '2026-09-25 17:00:00', 'TXN20260925-0118', 'Online', 'Posted', NULL),
(119, 29, 'Interest', 1200.00, '2026-09-28 17:15:00', 'TXN20260928-0119', 'Online', 'Posted', 'Annual FD interest'),
(120, 35, 'Interest', 2200.00, '2026-09-30 17:45:00', 'TXN20260930-0120', 'Online', 'Posted', 'Quarterly interest credit'),
(121, 38, 'Withdrawal', 307650.00, '2026-10-04 15:10:00', 'TXN20261004-0121', 'Branch', 'Posted', 'Full balance withdrawal'),
(122, 38, 'Fee', 350.00, '2026-10-04 15:25:00', 'TXN20261004-0122', 'Branch', 'Posted', 'Account closure charge'),
(123, 17, 'Withdrawal', 324250.00, '2026-10-04 15:50:00', 'TXN20261004-0123', 'Branch', 'Posted', 'Account closure withdrawal'),
(124, 17, 'Fee', 750.00, '2026-10-04 16:05:00', 'TXN20261004-0124', 'Branch', 'Posted', 'Closure processing fee'),
(125, 30, 'Withdrawal', 52000.00, '2026-10-08 15:20:00', 'TXN20261008-0125', 'Branch', 'Posted', 'Counter withdrawal'),
(126, 40, 'Deposit', 140000.00, '2026-10-12 12:30:00', 'TXN20261012-0126', 'Online', 'Posted', 'Retention credit'),
(127, 26, 'Fee', 300.00, '2026-10-15 18:00:00', 'TXN20261015-0127', 'Online', 'Posted', 'Overnight processing fee'),
(128, 39, 'Withdrawal', 15000.00, '2026-10-18 14:15:00', 'TXN20261018-0128', 'ATM', 'Posted', 'ATM withdrawal'),
(129, 1, 'Deposit', 96500.00, '2026-10-20 11:30:00', 'TXN20261020-0129', 'Online', 'Pending', 'Cheque clearing pending'),
(130, 11, 'Withdrawal', 45000.00, '2026-10-28 14:10:00', 'TXN20261028-0130', 'Branch', 'Pending', 'Pending branch verification'),
(131, 26, 'Fee', 500.00, '2026-11-05 18:00:00', 'TXN20261105-0131', 'Online', 'Pending', 'Pending statement fee'),
(132, 3, 'Withdrawal', 33500.00, '2026-11-09 13:00:00', 'TXN20261109-0132', 'ATM', 'Posted', 'ATM cash withdrawal'),
(133, 34, 'Withdrawal', 54000.00, '2026-11-10 16:05:00', 'TXN20261110-0133', 'Online', 'Pending', 'High-value NEFT hold'),
(134, 34, 'Deposit', 61500.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 28 DAY), '10:15:00'), 'TXN20261116-0134', 'Branch', 'Posted', 'Counter deposit'),
(135, 10, 'Withdrawal', 24500.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 26 DAY), '11:20:00'), 'TXN20261118-0135', 'ATM', 'Posted', 'ATM withdrawal'),
(136, 32, 'Fee', 425.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 24 DAY), '09:30:00'), 'TXN20261120-0136', 'Online', 'Posted', NULL),
(137, 25, 'Deposit', 50000.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 22 DAY), '12:30:00'), 'TXN20261122-0137', 'Online', 'Posted', 'Online deposit'),
(138, 1, 'Interest', 3200.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 20 DAY), '17:00:00'), 'TXN20261124-0138', 'Online', 'Posted', 'Quarterly savings interest'),
(139, 15, 'Deposit', 50000.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 18 DAY), '14:10:00'), 'TXN20261126-0139', 'Branch', 'Posted', 'Fixed top-up'),
(140, 40, 'Withdrawal', 53000.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 16 DAY), '13:40:00'), 'TXN20261128-0140', 'Online', 'Posted', 'Online fund transfer'),
(141, 29, 'Fee', 475.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 14 DAY), '10:45:00'), 'TXN20261130-0141', 'Online', 'Posted', NULL),
(142, 30, 'Interest', 3000.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 11 DAY), '18:00:00'), 'TXN20261203-0142', 'Online', 'Posted', 'Interest credit'),
(143, 20, 'Withdrawal', 7000.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 7 DAY), '15:50:00'), 'TXN20261207-0143', 'ATM', 'Posted', 'ATM withdrawal'),
(144, 7, 'Deposit', 83500.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 7 DAY), '16:00:00'), 'TXN20261207-0144', 'Online', 'Posted', 'December salary credit'),
(145, 6, 'Fee', 525.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 6 DAY), '14:40:00'), 'TXN20261208-0145', 'Online', 'Posted', 'Monthly account service fee'),
(146, 24, 'Withdrawal', 6000.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 6 DAY), '16:40:00'), 'TXN20261208-0146', 'ATM', 'Posted', 'ATM withdrawal'),
(147, 16, 'Deposit', 14000.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 5 DAY), '17:20:00'), 'TXN20261209-0147', 'Branch', 'Posted', 'Deposit top-up'),
(148, 4, 'Withdrawal', 39000.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 4 DAY), '11:20:00'), 'TXN20261210-0148', 'Branch', 'Posted', 'Partial premature draw'),
(149, 18, 'Withdrawal', 21500.00, TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL 1 DAY), '15:15:00'), 'TXN20261212-0149', 'Online', 'Posted', 'Online fund transfer out');

-- Verify initial sample row counts (Expected: 6 / 30 / 40 / 52 / 149)
SELECT 'Branches' AS table_name, COUNT(*) AS row_count FROM Branches
UNION ALL SELECT 'Customers', COUNT(*) FROM Customers
UNION ALL SELECT 'Accounts', COUNT(*) FROM Accounts
UNION ALL SELECT 'Account_Holders', COUNT(*) FROM Account_Holders
UNION ALL SELECT 'Account_Activity', COUNT(*) FROM Account_Activity;

-- Verify referential integrity of initial dataset (all orphan counts must be 0)
SELECT
    (SELECT COUNT(*) FROM Accounts a LEFT JOIN Branches b ON a.branch_id = b.branch_id WHERE b.branch_id IS NULL) AS orphan_accounts,
    (SELECT COUNT(*) FROM Account_Holders h LEFT JOIN Accounts a ON h.account_id = a.account_id WHERE a.account_id IS NULL) AS orphan_holder_accounts,
    (SELECT COUNT(*) FROM Account_Holders h LEFT JOIN Customers c ON h.customer_id = c.customer_id WHERE c.customer_id IS NULL) AS orphan_holder_customers,
    (SELECT COUNT(*) FROM Account_Activity act LEFT JOIN Accounts a ON act.account_id = a.account_id WHERE a.account_id IS NULL) AS orphan_activities;

-- -----------------------------------------------------------------------------
-- Pre-Mutation Baseline Queries (Phase 3 Dependency Rules: UC3, UC4, UC9, UC11)
-- Executed before Section 4 DDL modifications and Section 5 DML mutations so
-- UC3 (LL10000001 = 295825.00), UC4 (149 activity rows, remarks VARCHAR(150))
-- and UC11(c) (11 initial customer cities) preserve their documented outputs.
-- -----------------------------------------------------------------------------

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


-- =============================================================================
-- SECTION 4: DDL OPERATIONS (UC 13 - UC 17)
-- =============================================================================
-- Temporary Controlled Error-Testing Procedure (dropped at end of Section 12)
-- Captures expected SQL errors with CONTINUE HANDLER + GET DIAGNOSTICS without
-- suppressing unexpected errors (mismatches or unexpected successes trigger SIGNAL).
DELIMITER $$
DROP PROCEDURE IF EXISTS sp_expect_error$$
CREATE PROCEDURE sp_expect_error(
    IN p_test_id VARCHAR(20),
    IN p_desc VARCHAR(150),
    IN p_expected_errno INT,
    IN p_sql TEXT
)
BEGIN
    DECLARE v_sqlstate VARCHAR(10) DEFAULT NULL;
    DECLARE v_errno INT DEFAULT NULL;
    DECLARE v_msg TEXT DEFAULT NULL;
    DECLARE v_prepared TINYINT DEFAULT 0;
    DECLARE v_alert VARCHAR(255);

    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1
            v_sqlstate = RETURNED_SQLSTATE,
            v_errno    = MYSQL_ERRNO,
            v_msg      = MESSAGE_TEXT;
    END;

    SET @ll_dyn_sql = p_sql;
    PREPARE ll_stmt FROM @ll_dyn_sql;
    IF v_errno IS NULL THEN
        SET v_prepared = 1;
        EXECUTE ll_stmt;
    END IF;
    IF v_prepared = 1 THEN
        DEALLOCATE PREPARE ll_stmt;
    END IF;

    IF v_errno = p_expected_errno THEN
        SELECT p_test_id AS test_id,
               p_desc AS test_description,
               'EXPECTED CONSTRAINT FAILURE (PASS)' AS outcome,
               p_expected_errno AS expected_errno,
               v_errno AS actual_errno,
               v_sqlstate AS sql_state,
               v_msg AS error_message;
    ELSEIF v_errno IS NULL THEN
        SELECT p_test_id AS test_id,
               p_desc AS test_description,
               'UNEXPECTED EXECUTION SUCCESS (FAIL)' AS outcome,
               p_expected_errno AS expected_errno,
               NULL AS actual_errno,
               NULL AS sql_state,
               'Statement succeeded when failure was expected' AS error_message;
        SET v_alert = CONCAT('Test ', p_test_id, ' succeeded unexpectedly; expected errno ', p_expected_errno);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_alert;
    ELSE
        SELECT p_test_id AS test_id,
               p_desc AS test_description,
               'UNEXPECTED EXECUTION FAILURE (FAIL)' AS outcome,
               p_expected_errno AS expected_errno,
               v_errno AS actual_errno,
               v_sqlstate AS sql_state,
               v_msg AS error_message;
        SET v_alert = CONCAT('Test ', p_test_id, ' failed with errno ', v_errno, ' instead of expected ', p_expected_errno);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_alert;
    END IF;
END$$
DELIMITER ;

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
--   Account_Activity, Account_Holders, Accounts, Customers, Branches
-- Controlled negative test (original raw SQL: DROP TABLE Branches; -> ERROR 3730)
CALL sp_expect_error(
    'UC17',
    'Attempt to drop parent table Branches referenced by fk_accounts_branch',
    3730,
    'DROP TABLE Branches'
);


-- =============================================================================
-- SECTION 5: DML OPERATIONS (UC 18 - UC 21)
-- =============================================================================
-- Dependency note: UC 18 verifies the initial 6/30/40/52/149 counts before UC 19.
-- UC 19 and UC 20 mutate balances/statuses/cities required by UC 22 onward.

-- UC 18: Initial row counts and invalid FK INSERT failure
SELECT 'Branches' AS table_name, COUNT(*) AS row_count FROM Branches
UNION ALL SELECT 'Customers', COUNT(*) FROM Customers
UNION ALL SELECT 'Accounts', COUNT(*) FROM Accounts
UNION ALL SELECT 'Account_Holders', COUNT(*) FROM Account_Holders
UNION ALL SELECT 'Account_Activity', COUNT(*) FROM Account_Activity;

-- Controlled negative test (original raw SQL: INSERT INTO Accounts (account_number, branch_id, account_type, opening_date) VALUES ('LL10000099', 999, 'Savings', CURDATE()); -> ERROR 1452)
CALL sp_expect_error(
    'UC18',
    'Insert account with non-existent branch_id = 999 (FK violation)',
    1452,
    "INSERT INTO Accounts (account_number, branch_id, account_type, opening_date) VALUES ('LL10000099', 999, 'Savings', CURDATE())"
);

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

-- Controlled negative test (original raw SQL: DELETE FROM Branches WHERE branch_id = 1; -> ERROR 1451)
CALL sp_expect_error(
    'UC21',
    'Delete parent branch_id = 1 referenced by Accounts (ON DELETE RESTRICT)',
    1451,
    'DELETE FROM Branches WHERE branch_id = 1'
);


-- =============================================================================
-- SECTION 6: DQL AND CORE SQL QUERIES (UC 22 - UC 32, UC 60)
-- =============================================================================
-- Note: Baseline pre-DML SELECT queries (UC 3, UC 4, UC 9, UC 11) executed in
-- Section 3 above prior to UC 19/UC 20 state changes. Queries below reflect
-- post-UC 19/UC 20 state (34 Active accounts, 150 activity rows, Jodhpur city).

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

-- UC 60: BCNF verification query (branches exist independently of accounts)
SELECT branch_id, branch_name, city
FROM Branches
ORDER BY branch_id;

SELECT COUNT(*) AS branch1_accounts
FROM Accounts
WHERE branch_id = 1;


-- =============================================================================
-- SECTION 7: JOINS (UC 33 - UC 38, UC 55, UC 58)
-- =============================================================================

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


-- =============================================================================
-- SECTION 8: SUBQUERIES (UC 39 - UC 43)
-- =============================================================================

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


-- =============================================================================
-- SECTION 9: SET OPERATIONS (UC 12, UC 44 - UC 46)
-- =============================================================================
-- Requires MySQL 8.0.31 or later for native INTERSECT and EXCEPT.
-- Dependency note: UC 44 - UC 46 execute AFTER UC 20 (Jodhpur added) and BEFORE
-- UC 52 (customer 1 city changed to Noida).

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


-- =============================================================================
-- SECTION 10: DATABASE VIEWS (UC 48 - UC 52)
-- =============================================================================
-- All three persistent reporting views (vw_account_summary, vw_branch_summary,
-- vw_recent_activity) are created here before Section 11 grants manager access.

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

-- Controlled negative test (original raw SQL: UPDATE vw_active_customers SET customer_status = 'Inactive' WHERE customer_id = 1; -> ERROR 1369)
CALL sp_expect_error(
    'UC52',
    'Update vw_active_customers to Inactive violates WITH CHECK OPTION',
    1369,
    "UPDATE vw_active_customers SET customer_status = 'Inactive' WHERE customer_id = 1"
);

DROP VIEW vw_active_customers;


-- =============================================================================
-- SECTION 11: DATABASE SECURITY (UC 47)
-- =============================================================================
-- Least-privilege model:
--   ll_teller  : SELECT on Branches, Accounts, Account_Activity (INSERT revoked)
--   ll_manager : SELECT only on the 3 reporting views created in Section 10
--   ll_auditor : SELECT on all 5 base tables (read-only audit access)

-- UC 47: Database security (teller user, GRANT and REVOKE)
DROP USER IF EXISTS 'll_teller'@'localhost';
CREATE USER 'll_teller'@'localhost' IDENTIFIED BY 'Teller@123';

GRANT SELECT ON LedgerLine.Branches TO 'll_teller'@'localhost';
GRANT SELECT ON LedgerLine.Accounts TO 'll_teller'@'localhost';
GRANT SELECT, INSERT ON LedgerLine.Account_Activity TO 'll_teller'@'localhost';
SHOW GRANTS FOR 'll_teller'@'localhost';

REVOKE INSERT ON LedgerLine.Account_Activity FROM 'll_teller'@'localhost';
SHOW GRANTS FOR 'll_teller'@'localhost';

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

-- -----------------------------------------------------------------------------
-- MANUAL CLIENT-SESSION VERIFICATION (Cannot switch MySQL login inside one script)
-- To verify runtime ERROR 1142 enforcement from separate client sessions, run:
--   mysql -u ll_teller  -pTeller@123  LedgerLine -e "SELECT * FROM Customers;"            -- ERROR 1142
--   mysql -u ll_teller  -pTeller@123  LedgerLine -e "INSERT INTO Account_Activity ...;"   -- ERROR 1142
--   mysql -u ll_manager -pManager@123 LedgerLine -e "SELECT * FROM Accounts;"             -- ERROR 1142
--   mysql -u ll_auditor -pAuditor@123 LedgerLine -e "DELETE FROM Branches WHERE branch_id=6;" -- ERROR 1142
-- -----------------------------------------------------------------------------


-- =============================================================================
-- SECTION 12: DATA INTEGRITY AND VALIDATION TESTING
-- =============================================================================
-- Runs in strict SQL mode (set in Section 1). Every valid and boundary test
-- prints its outcome and immediately deletes its temporary row so the final
-- database instance remains completely clean.

SELECT @@sql_mode AS active_sql_mode;

-- -----------------------------------------------------------------------------
-- 12A. Valid Input Tests (V1 - V4)
-- -----------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------
-- 12B. Invalid Input Tests (I1 - I9) — Executed Safely via sp_expect_error
-- -----------------------------------------------------------------------------

-- I1: Duplicate account_number -> ERROR EXPECTED 1062
CALL sp_expect_error(
    'I1',
    'Duplicate account_number LL10000001 (uq_account_number)',
    1062,
    "INSERT INTO Accounts (account_number, branch_id, account_type, opening_date) VALUES ('LL10000001', 1, 'Savings', CURDATE())"
);

-- I2: Non-existent branch_id -> ERROR EXPECTED 1452
CALL sp_expect_error(
    'I2',
    'Non-existent branch_id = 999 in Accounts (fk_accounts_branch)',
    1452,
    "INSERT INTO Accounts (account_number, branch_id, account_type, opening_date) VALUES ('LL10000042', 999, 'Savings', CURDATE())"
);

-- I3: Invalid account_type 'Premium' -> ERROR EXPECTED 3819
CALL sp_expect_error(
    'I3',
    'Invalid account_type Premium (chk_account_type)',
    3819,
    "INSERT INTO Accounts (account_number, branch_id, account_type, opening_date) VALUES ('LL10000043', 1, 'Premium', CURDATE())"
);

-- I4: Negative activity amount -500.00 -> ERROR EXPECTED 3819
CALL sp_expect_error(
    'I4',
    'Negative activity amount -500.00 (chk_amount)',
    3819,
    "INSERT INTO Account_Activity (account_id, activity_type, amount, activity_datetime, reference_code, channel, activity_status, remarks) VALUES (1, 'Deposit', -500.00, NOW(), 'TXN-I4-0001', 'Branch', 'Posted', 'Negative amount test')"
);

-- I5: Negative balance update -100.00 -> ERROR EXPECTED 3819
CALL sp_expect_error(
    'I5',
    'Negative balance update -100.00 on account 1 (chk_balance)',
    3819,
    'UPDATE Accounts SET balance = -100.00 WHERE account_id = 1'
);

-- I6: NULL full_name in Customers -> ERROR EXPECTED 1048
CALL sp_expect_error(
    'I6',
    'NULL full_name in Customers (NOT NULL constraint)',
    1048,
    "INSERT INTO Customers (full_name, date_of_birth, email, phone, city, joined_date) VALUES (NULL, '1995-05-05', 'null.name@example.com', '9876590001', 'Delhi', '2025-01-01')"
);

-- I7: Duplicate primary key (1, 1) in Account_Holders -> ERROR EXPECTED 1062
CALL sp_expect_error(
    'I7',
    'Duplicate composite PK (1, 1) in Account_Holders',
    1062,
    "INSERT INTO Account_Holders (account_id, customer_id, holder_role, linked_date) VALUES (1, 1, 'Primary', CURDATE())"
);

-- I8: Delete parent branch_id=2 referenced by Accounts -> ERROR EXPECTED 1451
CALL sp_expect_error(
    'I8',
    'Delete parent branch_id = 2 referenced by Accounts (ON DELETE RESTRICT)',
    1451,
    'DELETE FROM Branches WHERE branch_id = 2'
);

-- I9: Customer under 18 years old on joined_date -> ERROR EXPECTED 3819
CALL sp_expect_error(
    'I9',
    'Customer under 18 years old on joined_date (chk_customer_age)',
    3819,
    "INSERT INTO Customers (full_name, date_of_birth, email, phone, city, joined_date) VALUES ('Underage Applicant', '2015-01-01', 'underage@example.com', '9876590002', 'Delhi', '2026-01-01')"
);

-- -----------------------------------------------------------------------------
-- 12C. Boundary-Value Tests (B1 - B6b)
-- -----------------------------------------------------------------------------

-- B1: Smallest positive activity amount 0.01 -> EXPECTED: ACCEPTED
INSERT INTO Account_Activity (
    account_id, activity_type, amount, activity_datetime,
    reference_code, channel, activity_status, remarks
)
VALUES (2, 'Deposit', 0.01, NOW(), 'TXN-B1-0001', 'Online', 'Pending', 'Boundary test B1');
SELECT 'B1 PASSED' AS test_outcome, activity_id, amount, reference_code
FROM Account_Activity WHERE reference_code = 'TXN-B1-0001';
DELETE FROM Account_Activity WHERE reference_code = 'TXN-B1-0001';

-- B2: Zero activity amount 0.00 -> ERROR EXPECTED 3819
CALL sp_expect_error(
    'B2',
    'Zero activity amount 0.00 (chk_amount)',
    3819,
    "INSERT INTO Account_Activity (account_id, activity_type, amount, activity_datetime, reference_code, channel, activity_status, remarks) VALUES (2, 'Deposit', 0.00, NOW(), 'TXN-B2-0001', 'Online', 'Pending', 'Boundary test B2')"
);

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
CALL sp_expect_error(
    'B4b',
    'Overflow DECIMAL(12,2) balance 10000000000.00',
    1264,
    "INSERT INTO Accounts (account_number, branch_id, account_type, opening_date, balance) VALUES ('LL10000046', 1, 'Fixed', CURDATE(), 10000000000.00)"
);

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
CALL sp_expect_error(
    'B5b',
    'Exceeds VARCHAR(20) reference_code (21 chars)',
    1406,
    "INSERT INTO Account_Activity (account_id, activity_type, amount, activity_datetime, reference_code, channel, activity_status, remarks) VALUES (2, 'Deposit', 100.00, NOW(), 'ABCDEFGHIJKLMNOPQRSTU', 'Online', 'Pending', 'Boundary test B5b')"
);

-- B6a: Exact 18th birthday on joined_date (2000-01-01 -> 2018-01-01) -> EXPECTED: ACCEPTED
INSERT INTO Customers (full_name, date_of_birth, email, phone, city, joined_date)
VALUES ('Boundary Adult', '2000-01-01', 'boundary.adult@example.com', '9876590003', 'Delhi', '2018-01-01');
SELECT 'B6a PASSED' AS test_outcome, customer_id, full_name, date_of_birth, joined_date
FROM Customers WHERE email = 'boundary.adult@example.com';
DELETE FROM Customers WHERE email = 'boundary.adult@example.com';

-- B6b: One day short of 18 years on joined_date (2000-01-01 -> 2017-12-31) -> ERROR EXPECTED 3819
CALL sp_expect_error(
    'B6b',
    'One day short of 18 years on joined_date (chk_customer_age)',
    3819,
    "INSERT INTO Customers (full_name, date_of_birth, email, phone, city, joined_date) VALUES ('Boundary Minor', '2000-01-01', 'boundary.minor@example.com', '9876590004', 'Delhi', '2017-12-31')"
);

-- -----------------------------------------------------------------------------
-- 12D. Cleanup Helper Procedure, Consistency Checks & Final Database Summary
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_expect_error;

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

-- Final verification of remaining objects, user roles and row counts (6/30/40/52/150)
SHOW FULL TABLES FROM LedgerLine;

SELECT 'Branches' AS table_name, COUNT(*) AS final_row_count FROM Branches
UNION ALL SELECT 'Customers', COUNT(*) FROM Customers
UNION ALL SELECT 'Accounts', COUNT(*) FROM Accounts
UNION ALL SELECT 'Account_Holders', COUNT(*) FROM Account_Holders
UNION ALL SELECT 'Account_Activity', COUNT(*) FROM Account_Activity;
