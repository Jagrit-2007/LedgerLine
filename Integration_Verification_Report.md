# LedgerLine — Single-File Integration & Verification Report

**Project:** LedgerLine – Banking & Account Management System  
**Course:** Database Management System (Semester-III, Batch 2025)  
**Department:** Department of Computer Science & Engineering, Chitkara University Institute of Engineering & Technology, Chitkara University, Punjab  
**Group / PID:** Group G13 | PID 15  
**Members:** Jagrit Bansal (2510990231), MD Kamran (2510990969), Deepali Goyal (2510991063), Tripti (2510990040)  
**Supervisor:** Mr. Anmol Saxena  
**Official Execution Script:** [LedgerLine_Complete_Database.sql](LedgerLine_Complete_Database.sql)  
**Verified Platform:** MySQL `8.4.13` (`mysql:8.4`, minimum required `8.0.31+` for native `INTERSECT` and `EXCEPT`)  

---

## 1. Original Files Inspected

Before integration, all available repository artifacts on local workspace `main` (synced with `origin/main` = `Jagrit-2007/LedgerLine`) were read and audited in full:

| Source Item | Status During Inspection | Purpose / Role in Integration |
| :--- | :--- | :--- |
| `01_LedgerLine_Schema_and_Data.sql` (406 lines) | Inspected & merged; archived in `archive/original_three_scripts_backup.tar.gz` | Database creation, 5-table InnoDB schema, constraints, initial sample dataset (`6/30/40/52/149`) |
| `02_LedgerLine_SQL_Tasks.sql` (698 lines) | Inspected & merged; archived in `archive/original_three_scripts_backup.tar.gz` | Executable tasks (`UC 3`–`UC 60`), views (`UC 48`–`UC 52`), and role security (`UC 47`) |
| `03_LedgerLine_Validation_Tests.sql` (213 lines) | Inspected & merged; archived in `archive/original_three_scripts_backup.tar.gz` | Strict SQL mode valid (`V1`–`V4`), invalid (`I1`–`I9`), boundary (`B1`–`B6b`), and consistency checks |
| [README.md](README.md) | Inspected & updated | Updated deliverables table, repository tree, and single-file Workbench/CLI execution instructions |
| [04_Theory_and_Normalization.md](04_Theory_and_Normalization.md) | Inspected (left unmodified) | Verified 60-UC mapping for theory UCs (`1, 2, 5, 6, 8, 10, 53–60`) |
| [ER_Figure1_Overview.png](ER_Figure1_Overview.png), [ER_Figure2_Relational_View.png](ER_Figure2_Relational_View.png), [03_ER_Diagram.png](03_ER_Diagram.png) | Verified present (left unmodified) | Conceptual/relational ER diagrams (`UC 7`) |
| `G13-PID15.pdf` | **Not present** locally or in `origin/main` | Checked workspace and `git ls-tree -r origin/main`; absent, therefore **not inspected** (no assumptions made) |

---

## 2. Integrated Architecture & Merged Sections

All three retired `.sql` scripts have been consolidated into **one official execution file**, [LedgerLine_Complete_Database.sql](LedgerLine_Complete_Database.sql) (1,574 lines), structured into 13 clearly delimited sections (`SECTION 0` through `SECTION 12`):

| Section | Contents Integrated | Original Source Mapping |
| :--- | :--- | :--- |
| **SECTION 0** | Project metadata, MySQL 8.0.31+ requirement, execution instructions, database-reset warning, section index, and verbatim Business Rules (`BR-01`–`BR-14`) | `01` header + new integration header |
| **SECTION 1** | Explicit reset warning, `DROP DATABASE IF EXISTS LedgerLine`, `CREATE DATABASE LedgerLine` (`utf8mb4` / `utf8mb4_unicode_ci`), `USE LedgerLine`, strict `sql_mode` | `01` + `03` (`STRICT_TRANS_TABLES`) |
| **SECTION 2** | 5 InnoDB tables (`Branches`, `Customers`, `Accounts`, `Account_Holders`, `Account_Activity`) with all PKs, composite PK, FKs (`ON DELETE RESTRICT`), `UNIQUE`, `NOT NULL`, `DEFAULT`, and `CHECK` constraints | `01` DDL |
| **SECTION 3** | Full sample data insertion (`6/30/40/52/149`), initial row-count & orphan-FK checks (`0/0/0/0`), plus pre-mutation baseline inspection queries (`UC 3`, `UC 4`, `UC 9`, `UC 11`) | `01` DML + `02` (`UC 3, 4, 9, 11`) |
| **SECTION 4** | Controlled negative-test stored-procedure helper (`sp_expect_error`), `UC 13` (`SHOW TABLES`), `UC 14`–`UC 16` (`ALTER TABLE` add/modify/drop), `UC 17` (`Branch_Practice` CTAS/DROP + expected `ERROR 3730`) | `02` (`UC 13`–`UC 17`) |
| **SECTION 5** | `UC 18` (row counts + expected FK `ERROR 1452`), `UC 19` (`LL10000001` ₹15,000 `Posted` deposit `295825.00 -> 310825.00`), `UC 20` (customer `5` -> Jodhpur; `LL10000020` -> `Closed`), `UC 21` (safe deletes + expected `ERROR 1451`) | `02` (`UC 18`–`UC 21`) |
| **SECTION 6** | Core DQL, filtering, ordering, aggregation, `GROUP BY`, `HAVING` (`UC 22`–`UC 32`), and `UC 60` BCNF branch check | `02` (`UC 22`–`UC 32`, `UC 60`) |
| **SECTION 7** | `INNER`, `LEFT`, `RIGHT`, `FULL OUTER JOIN` equivalent (`UNION`) queries (`UC 33`–`UC 38`), `UC 55` 1NF check, and `UC 58` lossless vs. lossy join demo | `02` (`UC 33`–`UC 38`, `UC 55`, `UC 58`) |
| **SECTION 8** | Single-row, multi-row, correlated, `IN`/`NOT IN`, `EXISTS`/`NOT EXISTS`, and `ALL`/`ANY` subqueries (`UC 39`–`UC 43`) | `02` (`UC 39`–`UC 43`) |
| **SECTION 9** | Set operations using `UNION`, `UNION ALL`, native `INTERSECT`, and native `EXCEPT` (`UC 12`, `UC 44`–`UC 46`) | `02` (`UC 12`, `UC 44`–`UC 46`) |
| **SECTION 10** | Reporting & updatable views (`vw_account_summary`, `vw_branch_summary`, `vw_recent_activity`, `vw_active_customers`) with `CREATE OR REPLACE VIEW`, `WITH CHECK OPTION`, expected `ERROR 1369`, and cleanup (`DROP VIEW vw_active_customers`) | `02` (`UC 48`–`UC 52`) |
| **SECTION 11** | Database security (`UC 47`): `ll_teller` (`GRANT`/`REVOKE INSERT`), `ll_manager` (grants on the 3 views created in Section 10), `ll_auditor` (`SELECT` on 5 base tables), `SHOW GRANTS`, plus documented manual `ERROR 1142` session commands | `02` (`UC 47` initial + continued) |
| **SECTION 12** | Validation & verification: valid tests (`V1`–`V4`), invalid tests (`I1`–`I9`), boundary tests (`B1`–`B6b`), `DROP PROCEDURE IF EXISTS sp_expect_error`, 3 final consistency queries (`0/0/0`), `SHOW FULL TABLES`, and final row counts (`6/30/40/52/150`) | `03` full suite + cleanup |

---

## 3. Complete 60-Use-Case Coverage Audit

Every use case from `UC 1` through `UC 60` is preserved with zero omitted queries or tests:

- **SQL Implementation ([LedgerLine_Complete_Database.sql](LedgerLine_Complete_Database.sql)) — 48 SQL use cases:** `UC 3, 4, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22–46, 47, 48–52, 55, 58, 60`.
- **ER Diagrams — `UC 7`:** [ER_Figure1_Overview.png](ER_Figure1_Overview.png), [ER_Figure2_Relational_View.png](ER_Figure2_Relational_View.png), [03_ER_Diagram.png](03_ER_Diagram.png).
- **Theory & Normalization ([04_Theory_and_Normalization.md](04_Theory_and_Normalization.md)) — Theory/supporting UCs:** `UC 1, 2, 3, 4, 5, 6, 8, 9, 10, 12, 14, 19, 47, 53, 54, 55, 56, 57, 58, 59, 60`.

All 60 UCs (`1..60`) map cleanly across the single SQL script, ER diagrams, and theory document with zero gaps.

---

## 4. Execution Order & State Dependencies Preserved

Concatenating Scripts 01–03 naively would break state-dependent queries and abort on negative tests. The integrated script preserves every documented dependency strictly:

1. **Schema & Data before SQL Tasks:** Sections 1–3 build the 5 tables (`InnoDB`, `utf8mb4`) and load `6/30/40/52/149` records before any query executes.
2. **Pre-DML Baseline (`UC 3`, `UC 4`, `UC 9`, `UC 11`) before Section 4–5:** Executes in Section 3 so `LL10000001` still holds `295825.00`, `Account_Activity` contains `149` rows, `remarks` is `VARCHAR(150)`, and `Customers` holds the initial `11` cities (`Jodhpur` not yet present).
3. **`UC 19` and `UC 20` (Section 5) before `UC 22+` (Sections 6–9):** Ensures `UC 22` onward reflect the ₹15,000 deposit (`LL10000001 -> 310825.00`, `150` activity rows, `17` recent Posted rows, `34` Active accounts, and city `Jodhpur`).
4. **Set Operations (`UC 12`, `UC 44`–`UC 46`, Section 9) before `UC 52` (Section 10):** Executes before `UC 52` updates `customer_id = 1` from `Delhi` to `Noida`.
5. **Views (Section 10) before `ll_manager` Grants (Section 11):** Creates/replaces `vw_account_summary`, `vw_branch_summary`, and `vw_recent_activity` before granting `SELECT` on those views to `'ll_manager'@'localhost'`. The original script split `UC 47` around `UC 48–52` for this reason; placing Section 11 right after Section 10 unifies security setup cleanly without altering grant behavior.
6. **Validation & Cleanup (Section 12) last:** Enforces strict `STRICT_TRANS_TABLES` mode, reverts all temporary `V1`–`V4` and `B1`/`B3`/`B4a`/`B5a`/`B6a` mutations, drops the temporary `sp_expect_error` procedure (`0` routines left in `LedgerLine`), and verifies the 3 integrity invariants.

---

## 5. Error-Handling Strategy & Integration Adaptations

Because [LedgerLine_Complete_Database.sql](LedgerLine_Complete_Database.sql) runs end-to-end without requiring `--force` (so unexpected errors fail loudly instead of being masked):

- **Controlled Negative-Test Harness (`sp_expect_error`):** Negative tests (`UC 17`, `UC 18`, `UC 21`, `UC 52`, `I1`–`I9`, `B2`, `B4b`, `B5b`, `B6b`) execute inside a temporary stored procedure (`DELIMITER $$`) using `DECLARE CONTINUE HANDLER FOR SQLEXCEPTION` + `GET DIAGNOSTICS CONDITION 1` to record `MYSQL_ERRNO`, `RETURNED_SQLSTATE`, and `MESSAGE_TEXT`.
  - Matches expected error code -> prints `EXPECTED CONSTRAINT FAILURE (PASS)`.
  - Unexpectedly succeeds -> prints `UNEXPECTED EXECUTION SUCCESS (FAIL)`.
  - Fails with wrong error code -> prints `UNEXPECTED EXECUTION FAILURE (FAIL)`.
- **Cleanup:** `DROP PROCEDURE IF EXISTS sp_expect_error;` executes in Section 12D after `B6b` so zero extra routines remain in the final schema (`INFORMATION_SCHEMA.ROUTINES = 0`).
- **Reserved Keyword Alias Adjustment:** Inside `sp_expect_error`, `GET DIAGNOSTICS ... RETURNED_SQLSTATE` projects as `AS sql_state` rather than unquoted `sqlstate` (a reserved SQL keyword in MySQL 8.x) so the procedure compiles cleanly without syntax errors.
- **No Unwanted Additions:** No new tables, columns, triggers, or business-rule alterations were introduced; `BR-13` (manual `UPDATE Accounts.balance`) remains completely intact.

---

## 6. Live Verification Results (`MySQL 8.4.13`)

Executed cleanly against a fresh Docker `mysql:8.4` (`8.4.13`) container using **only** the master script without `--force`:

```bash
mysql -uroot -prootpass --default-character-set=utf8mb4 --table -vvv < LedgerLine_Complete_Database.sql
```

### A. Core Execution Checks

| Verification Check | Result | Observed Evidence |
| :--- | :--- | :--- |
| Full single-file execution (`EXIT CODE` without `--force`) | **PASS** | `MASTER_EXIT=0`, `ZERO_FATAL_ERRORS` (`^ERROR ` count = `0`) |
| Schema creation & object types (`SHOW FULL TABLES`) | **PASS** | `5 BASE TABLE` (`Branches`, `Customers`, `Accounts`, `Account_Holders`, `Account_Activity`) + `3 VIEW` (`vw_account_summary`, `vw_branch_summary`, `vw_recent_activity`); `0` leftover temp tables (`Branch_Practice`, `vw_active_customers`) or procedures (`routines_remaining = 0`) |
| Section 3 initial row counts | **PASS** | `Branches = 6`, `Customers = 30`, `Accounts = 40`, `Account_Holders = 52`, `Account_Activity = 149` |
| Initial orphan-FK audit | **PASS** | `orphan_accounts = 0`, `orphan_holder_accounts = 0`, `orphan_holder_customers = 0`, `orphan_activities = 0` |
| Baseline & core SQL tasks (`UC 3`–`UC 60`) | **PASS** | `UC 11`: `9/9/11`; `UC 12`: `{1,2,3,4,5}`, `{1,2,3,4}`, `{5}`; `UC 19`: `LL10000001` `295825.00 -> 310825.00`; `UC 22`: `34` Active; `UC 33`: `52`; `UC 34` / `UC 50`: `17` recent Posted rows (`Deposit 6`, `Fee 3`, `Interest 2`, `Withdrawal 6`); `UC 51`: 6 branch rows exact; `UC 58`: `40 / 320 / 40` |
| Valid & positive boundary tests (`V1`–`V4`, `B1`, `B3`, `B4a`, `B5a`, `B6a`) | **PASS** | All 9 tests accepted, printed `PASSED`, and rolled back/deleted their temporary test rows |
| Section 12D consistency checks | **PASS** | `accounts_without_exactly_one_primary = 0`, `accounts_without_holder = 0`, `mismatched_balances = 0` |
| Final post-execution row counts | **PASS** | `Branches = 6`, `Customers = 30`, `Accounts = 40`, `Account_Holders = 52`, `Account_Activity = 150` (original `149` + `UC 19`'s `TXN-DEP-0001`) |

### B. Expected SQL Errors (All 17 Reported as `PASS`)

| Test / UC | Tested Constraint / Violation | Expected Error | Observed Outcome |
| :--- | :--- | :--- | :--- |
| `UC 17` | `DROP TABLE Branches` referenced by `fk_accounts_branch` | `3730` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`3730`) |
| `UC 18` | `INSERT INTO Accounts` with non-existent `branch_id = 999` | `1452` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`1452`) |
| `UC 21` | `DELETE FROM Branches WHERE branch_id = 1` (`ON DELETE RESTRICT`) | `1451` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`1451`) |
| `UC 52` | `UPDATE vw_active_customers SET customer_status='Inactive'` (`WITH CHECK OPTION`) | `1369` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`1369`) |
| `I1` | Duplicate `account_number` `'LL10000001'` (`uq_account_number`) | `1062` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`1062`) |
| `I2` | Non-existent `branch_id = 999` in `Accounts` (`fk_accounts_branch`) | `1452` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`1452`) |
| `I3` | Invalid `account_type = 'Premium'` (`chk_account_type`) | `3819` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`3819`) |
| `I4` | Negative `amount = -500.00` (`chk_amount`) | `3819` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`3819`) |
| `I5` | Negative `balance = -100.00` (`chk_balance`) | `3819` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`3819`) |
| `I6` | `NULL` `full_name` in `Customers` (`NOT NULL`) | `1048` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`1048`) |
| `I7` | Duplicate composite PK `(1, 1)` in `Account_Holders` | `1062` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`1062`) |
| `I8` | `DELETE FROM Branches WHERE branch_id = 2` (`ON DELETE RESTRICT`) | `1451` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`1451`) |
| `I9` | Customer age `< 18` on `joined_date` (`chk_customer_age`) | `3819` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`3819`) |
| `B2` | Zero `amount = 0.00` (`chk_amount`) | `3819` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`3819`) |
| `B4b` | Overflow `balance = 10000000000.00` (`DECIMAL(12,2)`) | `1264` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`1264`) |
| `B5b` | 21-char `reference_code` (`VARCHAR(20)` overflow) | `1406` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`1406`) |
| `B6b` | One day short of 18 years on `joined_date` (`chk_customer_age`) | `3819` | `EXPECTED CONSTRAINT FAILURE (PASS)` (`3819`) |

### C. Client-Session Privilege Verification (`UC 47` Runtime `ERROR 1142`)

After executing [LedgerLine_Complete_Database.sql](LedgerLine_Complete_Database.sql), separate MySQL sessions were opened for all three created accounts:

| Role (`@localhost`) | Allowed Operations Verified | Denied Operations Verified (`ERROR 1142`) |
| :--- | :--- | :--- |
| `'ll_teller'@'localhost'` | `SELECT` on `Branches` (`6`), `Accounts` (`40`), `Account_Activity` (`150`) | `SELECT * FROM Customers` -> `ERROR 1142`; `INSERT INTO Account_Activity` (after `REVOKE INSERT`) -> `ERROR 1142` |
| `'ll_manager'@'localhost'` | `SELECT` on `vw_account_summary` (`40`), `vw_branch_summary` (`6`), `vw_recent_activity` (`17`) | `SELECT * FROM Accounts` -> `ERROR 1142` |
| `'ll_auditor'@'localhost'` | `SELECT` on `Branches` (`6`), `Customers` (`30`), `Accounts` (`40`), `Account_Holders` (`52`), `Account_Activity` (`150`) | `DELETE FROM Branches WHERE branch_id = 6` -> `ERROR 1142`; `SELECT * FROM vw_branch_summary` -> `ERROR 1142` |

---

## 7. Remaining Limitations & Operational Notes

1. **Privileged Login Required:** Because [LedgerLine_Complete_Database.sql](LedgerLine_Complete_Database.sql) executes `DROP DATABASE`, `CREATE DATABASE`, `DROP USER`, `CREATE USER`, and `GRANT`, it must be executed by `root` or an account with DDL + `CREATE USER` / `GRANT OPTION` privileges.
2. **Destructive Clean Re-Run Model:** Sections 4–12 mutate schema temporarily (`UC 14–16`) and data (`UC 19`, `UC 20`, `UC 52`). Re-running Sections 4–12 standalone is unsupported; always run cleanly from Section 1 (`DROP DATABASE IF EXISTS LedgerLine`).
3. **Runtime `ERROR 1142` Privilege Tests Require Separate Client Sessions:** Standard MySQL SQL scripts cannot switch authenticated session users mid-script without external client reconnects, so Section 11 verifies `SHOW GRANTS` inline and documents the exact CLI test commands executed separately in Section 6C above.
4. **Dynamic `CURDATE()` Rolling Window (`UC 25`, `UC 34`, `UC 50`):** Recent-activity timestamps in Section 3 are anchored relative to `CURDATE()` via `DATE_SUB`, so activity counts remain consistent inside the 30-day window on the day executed (`17` recent Posted records), while exact calendar dates shift with execution date.
5. **Absent Project PDF (`G13-PID15.pdf`):** Checked locally and on `origin/main`; because no PDF report exists in the repository, cross-checking against that PDF was not possible and is reported here rather than assumed.
