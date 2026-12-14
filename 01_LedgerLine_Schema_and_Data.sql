-- =============================================================================
-- LedgerLine - Banking & Account Management System
-- Script 01: Schema Definition and Sample Data
-- Platform : MySQL 8.0 (8.0.31+ required for INTERSECT and EXCEPT in Script 02)
-- Engine   : InnoDB | Charset: utf8mb4
-- Academic Project (Fictional Data) - Chitkara University, CSE Sem-III, G13, PID 15
-- =============================================================================
--
-- BUSINESS RULES:
-- BR-01 Every branch, customer, account and activity record has a unique system-generated identifier (AUTO_INCREMENT primary key).
-- BR-02 Account numbers are unique fictional values in the format LL followed by eight digits (e.g. LL10000001); branch codes and customer emails are also unique.
-- BR-03 Every account belongs to exactly one valid branch; the branch_id foreign key in Accounts is mandatory.
-- BR-04 Every account has at least one account holder: exactly one Primary holder and any number of Joint holders recorded in Account_Holders.
-- BR-05 A customer may hold many accounts and an account may have many customers; the pair (account_id, customer_id) is unique.
-- BR-06 Account type is Savings, Current, Salary or Fixed. Account status is Active, Dormant or Closed and defaults to Active.
-- BR-07 Balances are DECIMAL(12,2), default 0.00 and never negative (no overdraft).
-- BR-08 Activity amounts are greater than zero. Deposit and Interest increase the balance; Withdrawal and Fee decrease it.
-- BR-09 Every activity record has a unique reference code, a channel (Branch, ATM or Online) and a status (Posted, Pending or Rejected; default Posted).
-- BR-10 A withdrawal or fee must not exceed the available balance. A Rejected record is kept for audit and does not change the balance.
-- BR-11 Account closure is recorded by setting account_status to Closed. Holder and activity history is never erased; parents with children cannot be deleted (ON DELETE RESTRICT).
-- BR-12 New Posted activity is recorded only for Active accounts; the status is checked before inserting.
-- BR-13 Simplified balance model: Accounts.balance is changed by an explicit UPDATE whenever a Posted activity is recorded (NO triggers).
-- BR-14 A customer is at least 18 years old on the joined_date. All data is fictional.

DROP DATABASE IF EXISTS LedgerLine;
CREATE DATABASE LedgerLine CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE LedgerLine;

-- -----------------------------------------------------------------------------
-- 1. DDL: Tables and Constraints (Parent tables before child tables)
-- -----------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------
-- 2. DML: Sample Data
-- -----------------------------------------------------------------------------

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

-- Quick row-count summary after initial load
SELECT 'Branches' AS table_name, COUNT(*) AS row_count FROM Branches
UNION ALL SELECT 'Customers', COUNT(*) FROM Customers
UNION ALL SELECT 'Accounts', COUNT(*) FROM Accounts
UNION ALL SELECT 'Account_Holders', COUNT(*) FROM Account_Holders
UNION ALL SELECT 'Account_Activity', COUNT(*) FROM Account_Activity;
