# LedgerLine – Banking & Account Management System

**Course:** Database Management System (Semester-III, Batch 2025)  
**Department:** Department of Computer Science & Engineering, Chitkara University Institute of Engineering & Technology, Chitkara University, Punjab  
**Supervisor:** Mr. Anmol Saxena  
**Group:** G13 | **PID:** 15  
**Members:**
- Jagrit Bansal (2510990231)
- MD Kamran (2510990969)
- Deepali Goyal (2510991063)
- Tripti (2510990040)

**Platform:** MySQL 8.0 (8.0.31 or later, required for `INTERSECT` and `EXCEPT`) and MySQL Workbench  
Verified on MySQL 8.4.13 (Docker mysql:8.4). Requires MySQL 8.0.31 or later; no features specific to 8.4 are used.  
**Storage Engine & Charset:** InnoDB, `utf8mb4`

---

## 1. Project Context

### Business Scenario
LedgerLine is a fictional retail bank with several branches. It keeps records of customers, the accounts they open at each branch, the people who hold each account (including joint accounts), and the deposits, withdrawals, fees and interest posted to every account. Staff need accurate records and fast retrieval for balance enquiries, recent-activity reviews and branch summaries.

### Problem Statement
- Customer and account details are scattered.
- Joint accounts cannot be recorded reliably without modelling the many-to-many link between customers and accounts.
- Deposits and withdrawals are not recorded consistently.
- Management cannot easily compare branches or account types.
- Different staff roles need different, limited access.

### Objective
Design and implement a relational MySQL database for customer, branch, account and account-holder management and account activity records, then use SQL to retrieve balances, review recent activity and summarise activity by branch, account type and period.

### Scope
Academic project using fictional data only. Out of scope: loans, fund transfers, cards, billing, and any web or mobile frontend. Implemented strictly in MySQL and MySQL Workbench.

### Functional Requirements

| Module | Requirement |
| :--- | :--- |
| Customer Management | Maintain customer profiles with fictional contact details, joining date and status. |
| Branch Management | Store branch codes, names, cities and contact numbers. |
| Account Management | Maintain account numbers, types, opening dates, balances and statuses for each branch. |
| Account Holders | Support single and joint ownership via the `Account_Holders` junction table. |
| Deposits & Withdrawals | Record deposits, withdrawals, fees and interest as account activity with reference codes and statuses. |
| Activity Review | Review recent and historical activity by account, branch, channel and date range. |
| Banking Summaries | Summarise balances and activity by branch, account type and month. |
| Data Integrity | Enforce keys, unique values, valid statuses and positive amounts using constraints. |
| Report Views | Reusable views for account, branch and recent-activity reporting. |
| Database Security | Restrict access to selected tables and operations using `GRANT` and `REVOKE`. |
| Normalization Review | Verify the schema using functional dependencies, decomposition and normal forms (1NF to BCNF). |

### Learning Outcomes Covered
- DBMS architecture, users, schema, instance, metadata
- Keys, entities, relationships, cardinalities and ER diagram
- Domains, tuples, relations, constraints and ER-to-relational mapping
- Relational algebra (selection, projection, set operations)
- DDL and DML
- `SELECT` / `WHERE` / `ORDER BY` / aggregates / `GROUP BY` / `HAVING`
- `INNER`, `LEFT`, `RIGHT` and `FULL`-join-equivalent queries and subqueries
- `UNION`, `INTERSECT`, `MINUS`-equivalent (`EXCEPT`) and `GRANT` / `REVOKE`
- Views (`CREATE VIEW`, `CREATE OR REPLACE VIEW`, `WITH CHECK OPTION`)
- Functional dependencies, decomposition, lossless join, dependency preservation and normalization (1NF to BCNF)

---

## 2. Business Rules

- **BR-01** Every branch, customer, account and activity record has a unique system-generated identifier (`AUTO_INCREMENT` primary key).
- **BR-02** Account numbers are unique fictional values in the format `LL` followed by eight digits (e.g. `LL10000001`); branch codes and customer emails are also unique.
- **BR-03** Every account belongs to exactly one valid branch; the `branch_id` foreign key in `Accounts` is mandatory.
- **BR-04** Every account has at least one account holder: exactly one `Primary` holder and any number of `Joint` holders recorded in `Account_Holders`.
- **BR-05** A customer may hold many accounts and an account may have many customers; the pair `(account_id, customer_id)` is unique.
- **BR-06** Account type is `Savings`, `Current`, `Salary` or `Fixed`. Account status is `Active`, `Dormant` or `Closed` and defaults to `Active`.
- **BR-07** Balances are `DECIMAL(12,2)`, default `0.00` and never negative (no overdraft).
- **BR-08** Activity amounts are greater than zero. `Deposit` and `Interest` increase the balance; `Withdrawal` and `Fee` decrease it.
- **BR-09** Every activity record has a unique reference code, a channel (`Branch`, `ATM` or `Online`) and a status (`Posted`, `Pending` or `Rejected`; default `Posted`).
- **BR-10** A withdrawal or fee must not exceed the available balance. A `Rejected` record is kept for audit and does not change the balance.
- **BR-11** Account closure is recorded by setting `account_status` to `Closed`. Holder and activity history is never erased; parents with children cannot be deleted (`ON DELETE RESTRICT`).
- **BR-12** New `Posted` activity is recorded only for `Active` accounts; the status is checked before inserting.
- **BR-13** Simplified balance model: `Accounts.balance` is changed by an explicit `UPDATE` whenever a `Posted` activity is recorded (NO triggers).
- **BR-14** A customer is at least 18 years old on the `joined_date`. All data is fictional.

---

## 3. Deliverables

| File | Description |
| :--- | :--- |
| [00_README.md](00_README.md) | Project context, business rules, relationships table, data dictionary, run instructions and state notes |
| [01_LedgerLine_Schema_and_Data.sql](01_LedgerLine_Schema_and_Data.sql) | `CREATE DATABASE`, tables, constraints and fictional sample data |
| [02_LedgerLine_SQL_Tasks.sql](02_LedgerLine_SQL_Tasks.sql) | Executable SQL tasks (UC3–UC60), report views and access control |
| [03_LedgerLine_Validation_Tests.sql](03_LedgerLine_Validation_Tests.sql) | Valid, invalid, boundary and consistency integrity tests |
| [04_Theory_and_Normalization.md](04_Theory_and_Normalization.md) | Architecture, relational theory and 1NF–BCNF normalization proofs |
| [ER_Figure1_Overview.png](ER_Figure1_Overview.png) | Figure 1: Crow's-foot entity-relationship overview |
| [ER_Figure2_Relational_View.png](ER_Figure2_Relational_View.png) | Figure 2: Relational schema diagram with PK, FK and UK tags |
| [03_ER_Diagram.png](03_ER_Diagram.png) | Figure 3: Chen-style conceptual ER diagram |

---

## 4. Database Relationships & Data Dictionary

### Table 2: Relationships Summary

*(In each 1:M relationship, the "many" side holds the foreign key.)*

| Relationship | Cardinality | Participation | Implementation |
| :--- | :--- | :--- | :--- |
| `Branches` – `Accounts` | `1 : M` | Branch partial, Account total | `branch_id` FK in `Accounts` (`NOT NULL`, `ON DELETE RESTRICT`) |
| `Customers` – `Accounts` | `M : N` | Customer partial, Account total | Resolved by associative junction table `Account_Holders` |
| `Customers` – `Account_Holders` | `1 : M` | Customer partial, Holder row total | `customer_id` FK in `Account_Holders` (`ON DELETE RESTRICT`) |
| `Accounts` – `Account_Holders` | `1 : M` | Account total, Holder row total | `account_id` FK in `Account_Holders` (`ON DELETE RESTRICT`) |
| `Accounts` – `Account_Activity` | `1 : M` | Account partial, Activity total | `account_id` FK in `Account_Activity` (`NOT NULL`, `ON DELETE RESTRICT`) |

`Account_Holders` is the associative entity; its composite primary key `(account_id, customer_id)` also carries the relationship attributes `holder_role` and `linked_date`.

### Data Dictionary

#### 1. `Branches`

| Column | Type | Key / Constraint | Description |
| :--- | :--- | :--- | :--- |
| `branch_id` | `INT` | `PK`, `AUTO_INCREMENT`, `NOT NULL` | Branch identifier |
| `branch_code` | `VARCHAR(10)` | `UNIQUE` (`uq_branch_code`), `NOT NULL` | Branch code, e.g. `LLB01` |
| `branch_name` | `VARCHAR(80)` | `NOT NULL` | Official branch name |
| `city` | `VARCHAR(50)` | `NOT NULL` | City where the branch operates |
| `phone` | `VARCHAR(20)` | `NULL` | Branch contact number |
| `opened_date` | `DATE` | `NOT NULL` | Date the branch opened |

#### 2. `Customers`

| Column | Type | Key / Constraint | Description |
| :--- | :--- | :--- | :--- |
| `customer_id` | `INT` | `PK`, `AUTO_INCREMENT`, `NOT NULL` | Customer identifier |
| `full_name` | `VARCHAR(100)` | `NOT NULL` | Customer full name |
| `date_of_birth` | `DATE` | `NOT NULL`, `CHECK (date_of_birth <= DATE_SUB(joined_date, INTERVAL 18 YEAR))` | Customer date of birth |
| `email` | `VARCHAR(100)` | `UNIQUE` (`uq_customer_email`), `NOT NULL` | Fictional e-mail |
| `phone` | `VARCHAR(20)` | `NOT NULL` | Fictional 10-digit contact number |
| `city` | `VARCHAR(50)` | `NOT NULL` | Customer city of residence |
| `customer_status` | `VARCHAR(10)` | `NOT NULL`, `DEFAULT 'Active'`, `CHECK (IN ('Active','Inactive'))` | `Active` or `Inactive` |
| `joined_date` | `DATE` | `NOT NULL` | Date the customer joined (`age >= 18`) |

#### 3. `Accounts`

| Column | Type | Key / Constraint | Description |
| :--- | :--- | :--- | :--- |
| `account_id` | `INT` | `PK`, `AUTO_INCREMENT`, `NOT NULL` | Account identifier |
| `account_number` | `VARCHAR(12)` | `UNIQUE` (`uq_account_number`), `NOT NULL`, `CHECK (REGEXP '^LL[0-9]{8}$')` | e.g. `LL10000001` |
| `branch_id` | `INT` | `FK -> Branches(branch_id)` (`ON DELETE RESTRICT`), `NOT NULL` | Maintaining branch |
| `account_type` | `VARCHAR(10)` | `NOT NULL`, `CHECK (IN ('Savings','Current','Salary','Fixed'))` | Account product category |
| `opening_date` | `DATE` | `NOT NULL` | Date the account was opened |
| `balance` | `DECIMAL(12,2)` | `NOT NULL`, `DEFAULT 0.00`, `CHECK (balance >= 0)` | Current balance |
| `account_status` | `VARCHAR(10)` | `NOT NULL`, `DEFAULT 'Active'`, `CHECK (IN ('Active','Dormant','Closed'))` | Current lifecycle status |

#### 4. `Account_Holders`

| Column | Type | Key / Constraint | Description |
| :--- | :--- | :--- | :--- |
| `account_id` | `INT` | `PK (1)`, `FK -> Accounts(account_id)` (`ON DELETE RESTRICT`), `NOT NULL` | Linked account identifier |
| `customer_id` | `INT` | `PK (2)`, `FK -> Customers(customer_id)` (`ON DELETE RESTRICT`), `NOT NULL` | Linked customer identifier |
| `holder_role` | `VARCHAR(10)` | `NOT NULL`, `DEFAULT 'Primary'`, `CHECK (IN ('Primary','Joint'))` | `Primary` or `Joint` |
| `linked_date` | `DATE` | `NOT NULL` | Date linked to the account |

#### 5. `Account_Activity`

| Column | Type | Key / Constraint | Description |
| :--- | :--- | :--- | :--- |
| `activity_id` | `INT` | `PK`, `AUTO_INCREMENT`, `NOT NULL` | Activity identifier |
| `account_id` | `INT` | `FK -> Accounts(account_id)` (`ON DELETE RESTRICT`), `NOT NULL` | Target account identifier |
| `activity_type` | `VARCHAR(12)` | `NOT NULL`, `CHECK (IN ('Deposit','Withdrawal','Fee','Interest'))` | `Deposit`, `Withdrawal`, `Fee`, `Interest` |
| `amount` | `DECIMAL(12,2)` | `NOT NULL`, `CHECK (amount > 0)` | Positive activity amount |
| `activity_datetime` | `DATETIME` | `NOT NULL` | Date and time of the activity |
| `reference_code` | `VARCHAR(20)` | `UNIQUE` (`uq_reference_code`), `NOT NULL` | Unique reference code |
| `channel` | `VARCHAR(10)` | `NOT NULL`, `DEFAULT 'Branch'`, `CHECK (IN ('Branch','ATM','Online'))` | Transaction channel |
| `activity_status` | `VARCHAR(10)` | `NOT NULL`, `DEFAULT 'Posted'`, `CHECK (IN ('Posted','Pending','Rejected'))` | Processing status |
| `remarks` | `VARCHAR(150)` | `NULL` | Optional note |

---

## 5. How to Run & Run-Order Notes

> **Note:** Recent-activity queries (UC25, UC34, UC50) use `CURDATE()`, so their dates change with the day you run them. Run all scripts on the same day when capturing screenshots for the report.

### Running via MySQL CLI

```bash
mysql -u root -p < 01_LedgerLine_Schema_and_Data.sql
mysql -u root -p --force LedgerLine < 02_LedgerLine_SQL_Tasks.sql
mysql -u root -p --force LedgerLine < 03_LedgerLine_Validation_Tests.sql
```

*(Use `--force` on Scripts `02` and `03` because they include deliberate constraint/FK failure tests marked `-- ERROR EXPECTED nnnn`.)*

### Running via MySQL Workbench
1. Ensure you are connected to a **MySQL 8.0.31+** instance (required for `INTERSECT` and `EXCEPT` in UC12, UC45 and UC46).
2. Open and execute `01_LedgerLine_Schema_and_Data.sql` (Lightning Bolt icon). It begins with `DROP DATABASE IF EXISTS LedgerLine; CREATE DATABASE LedgerLine; USE LedgerLine;` so it builds a clean database from scratch.
3. Open `02_LedgerLine_SQL_Tasks.sql` and execute statements in order (or turn off "Stop on Errors" if running the whole script, because deliberate negative tests raise expected MySQL errors `3730`, `1452`, `1451` and `1369`).
4. Open `03_LedgerLine_Validation_Tests.sql` and execute in strict SQL mode (`STRICT_TRANS_TABLES`) to run valid, invalid, boundary and consistency checks.

### Run-Order and State Dependencies
- **Run `01`, then `02`, then `03` on a fresh database.** Script `02` is **not idempotent**: UC14–UC16 add and drop a column and constraints, while UC19, UC20 and UC52 modify data. Always re-run Script `01` before re-running Script `02`.
- **UC3 and UC4** run before **UC19** (account `LL10000001` still holds `295825.00` and `Account_Activity` has `149` rows).
- **UC19 and UC20** run before **UC22 onward** (`34` Active accounts, `150` activity rows, `17` recent Posted rows, and `Jodhpur` city present).
- **UC44–UC46** run before **UC52** (UC52 updates `customer_id = 1`'s city to `Noida`, and the report does not revert it).
- Views (`vw_account_summary`, `vw_branch_summary`, `vw_recent_activity`) are created in **UC48–UC51**, so the **`ll_manager` `GRANT` statements (UC47 continued)** are placed immediately after the views exist.
- **Script `03`** deletes or reverts every valid/boundary test row it inserts or updates so the post-`02` sample data remains intact.

---

## 6. Future Enhancements (Out of Scope / Not Implemented)

- A trigger or stored procedure that inserts activity and updates `Accounts.balance` atomically in one transaction
- Database-level enforcement of exactly one `Primary` holder per account
- Fund transfers between accounts, loans, debit/credit cards and billing
- Automatic scheduled interest posting
- Web or mobile frontend application
- Audit logging tables and interactive dashboard reporting
