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

## 3. Deliverables & Repository Structure

> **Official SQL Execution File:** [LedgerLine_Complete_Database.sql](LedgerLine_Complete_Database.sql) is the **only official SQL execution file** for this project. It integrates the schema, fictional sample dataset, all executable use cases, reporting views, access control, and validation test suite into one ordered script (Sections 0–12). The three legacy pre-merge SQL scripts are preserved only as a compressed reference archive in `archive/` and are not separate execution steps.

| File | Description |
| :--- | :--- |
| [LedgerLine_Complete_Database.sql](LedgerLine_Complete_Database.sql) | **Single official executable SQL script (Sections 0–12):** database creation, schema, sample data (`6/30/40/52/149`), DDL/DML/DQL/joins/subqueries/set operations (UC3–UC60), views, `GRANT`/`REVOKE`, and validation/consistency tests |
| [README.md](README.md) | Project context, business rules, relationships table, data dictionary, single-file execution instructions, and state notes |
| [Integration_Verification_Report.md](Integration_Verification_Report.md) | Technical integration report covering file merge mapping, 60-UC coverage, dependency order, error handling, and MySQL 8.4.13 verification results |
| [04_Theory_and_Normalization.md](04_Theory_and_Normalization.md) | Architecture, relational theory, and 1NF–BCNF normalization proofs |
| [ER_Figure1_Overview.png](ER_Figure1_Overview.png) | Figure 1: Crow's-foot entity-relationship overview |
| [ER_Figure2_Relational_View.png](ER_Figure2_Relational_View.png) | Figure 2: Relational schema diagram with PK, FK, and UK tags |
| [03_ER_Diagram.png](03_ER_Diagram.png) | Figure 3: Chen-style conceptual ER diagram |
| `archive/original_three_scripts_backup.tar.gz` | Compressed read-only backup of the three legacy pre-integration `.sql` scripts (reference only; not required to install or run LedgerLine) |

```text
LedgerLine/
├── LedgerLine_Complete_Database.sql       <-- Single official executable SQL file
├── README.md
├── Integration_Verification_Report.md
├── 04_Theory_and_Normalization.md
├── ER_Figure1_Overview.png
├── ER_Figure2_Relational_View.png
├── 03_ER_Diagram.png
└── archive/
    └── original_three_scripts_backup.tar.gz
```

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

> **Official Single-File Execution:** Use **only** [LedgerLine_Complete_Database.sql](LedgerLine_Complete_Database.sql) to deploy, demonstrate, and validate the database. A **clean installation** (top-to-bottom execution from Section 1) is required.
>
> **Database-Reset Warning:** Section 1 executes `DROP DATABASE IF EXISTS LedgerLine; CREATE DATABASE LedgerLine;`. Running this script permanently deletes any existing `LedgerLine` database and all data inside it. Back up any existing data before executing.
>
> **Date-Window Note:** Recent-activity queries (`UC25`, `UC34`, `UC50`) use `CURDATE()`, so their timestamps reflect the day you execute the script. Run the complete script in one session when capturing screenshots for the report.

### Running via MySQL Workbench (Recommended)
1. **Open MySQL Workbench.**
2. **Connect to a compatible MySQL server** (**MySQL 8.0.31 or later** is required for native `INTERSECT` and `EXCEPT` in UC12, UC45, and UC46; verified on MySQL 8.4.13). Connect with an administrative (`root` / DBA) account capable of running `CREATE DATABASE`, `CREATE USER`, and `GRANT`.
3. **Open `LedgerLine_Complete_Database.sql`** (`File -> Open SQL Script...`).
4. **Review the database-reset warning** in Section 0 and Section 1 before running so you do not overwrite an existing `LedgerLine` database unintentionally.
5. **Execute the script in its documented order** (click the Lightning Bolt icon to run top-to-bottom from Section 1 through Section 12). Expected negative tests (`UC17`, `UC18`, `UC21`, `UC52`, `I1`–`I9`, `B2`, `B4b`, `B5b`, `B6b`) are handled safely via a controlled `sp_expect_error` stored-procedure block (`CONTINUE HANDLER` + `GET DIAGNOSTICS`), so the script runs cleanly without stopping on expected errors or requiring error-suppression modes. Do not execute Sections 4–12 standalone without resetting via Sections 1–3.
6. **Check the final database and validation results:** verify Section 3 initial row counts (`6 / 30 / 40 / 52 / 149`), Section 12 expected error outcomes (`EXPECTED CONSTRAINT FAILURE (PASS)`), zero integrity mismatches (`0 / 0 / 0`), and final counts (`6 / 30 / 40 / 52 / 150` across the 5 base tables plus 3 reporting views). Optionally test runtime `ERROR 1142` privilege denials using the manual client-session commands documented at the end of Section 11 (`ll_teller`, `ll_manager`, `ll_auditor`).

### Running via MySQL CLI (Alternative)

```bash
mysql -u root -p < LedgerLine_Complete_Database.sql
```

*(Note: `--force` is **not** required and should be omitted so any unexpected SQL error halts execution immediately rather than being masked, while all expected negative tests report cleanly through `sp_expect_error`.)*

### Internal Execution Order & State Dependencies
- **Clean-installation requirement & non-idempotency:** Sections 4–12 modify schema and data (`UC14–UC16` add and drop a column and check constraints; `UC19`, `UC20`, and `UC52` update rows; `UC47` recreates three users). Running Sections 4–12 standalone without Sections 1–3 violates state prerequisites. Always execute from Section 1 on a clean instance.
- **Section 3 (Baseline before DML/DDL):** `UC3`, `UC4`, `UC9`, and `UC11` execute in Section 3 right after initial `6/30/40/52/149` data insertion, while account `LL10000001` still holds `295825.00`, `Account_Activity` has `149` rows, `remarks` is `VARCHAR(150)`, and `Customers` holds `11` cities (`Jodhpur` not yet added).
- **Section 5 (DML) before Sections 6–9:** `UC19` (₹15,000 deposit on `LL10000001` -> `310825.00`, `150` activity rows) and `UC20` (Customer `5` updated to `Jodhpur`; `LL10000020` closed -> `34` Active accounts) execute before `UC22` onward.
- **Section 9 (Set Ops) before UC52:** `UC12`, `UC44`, `UC45`, and `UC46` execute before `UC52` modifies `customer_id = 1`'s city to `Noida`.
- **Section 10 (Views) before Section 11 (`ll_manager` Grants):** `vw_account_summary`, `vw_branch_summary`, and `vw_recent_activity` are created/updated in Section 10 before `ll_manager` is granted `SELECT` on those three views in Section 11 (`UC47`). `vw_active_customers` is created and dropped within `UC52`.
- **Section 12 (Validation & Cleanup):** Executes under `STRICT_TRANS_TABLES`, deletes or reverts every temporary valid/boundary row (`V1`–`V4`, `B1`, `B3`, `B4a`, `B5a`, `B6a`), drops the temporary `sp_expect_error` helper procedure, and runs the three final consistency checks (`0 / 0 / 0`).

---

## 6. Future Enhancements (Out of Scope / Not Implemented)

- A trigger or stored procedure that inserts activity and updates `Accounts.balance` atomically in one transaction
- Database-level enforcement of exactly one `Primary` holder per account
- Fund transfers between accounts, loans, debit/credit cards and billing
- Automatic scheduled interest posting
- Web or mobile frontend application
- Audit logging tables and interactive dashboard reporting
