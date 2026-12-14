# LedgerLine – DBMS Theory & Normalization Review (1NF to BCNF)

**Project:** LedgerLine – Banking & Account Management System  
**Course:** Database Management System (Semester-III, Batch 2025), Chitkara University, Punjab  
**Group:** G13 | **PID:** 15 | **Supervisor:** Mr. Anmol Saxena  

---

## 3.1 Design Assumptions & Normal Form Overview

### Core Modelling Assumptions
- Account numbers (`LL` + 8 digits) and customer e-mail addresses are unique across the bank and are never reused once assigned.
- A customer's age is derived from `date_of_birth` and `joined_date` (or `CURDATE()`) and is **not** stored as a column, preventing stale derived values.
- All monetary data and customer records are fictional and stored with `InnoDB` and `utf8mb4`.

### Summary of Normal Forms in LedgerLine
- **1NF (Atomic Values):** Every column holds a single atomic value with no repeating groups; joint account holders are stored as separate rows in `Account_Holders` rather than delimited lists.
- **2NF (No Partial Dependencies):** Only `Account_Holders` has a composite primary key `(account_id, customer_id)`; both non-key attributes (`holder_role`, `linked_date`) depend on the entire composite key.
- **3NF (No Transitive Dependencies):** `branch_name` and branch `city` are stored only in `Branches`; customer details such as `full_name` (`customer_name`) are stored only in `Customers`, eliminating transitive dependencies from `Accounts` and `Account_Holders`.
- **BCNF (Every Determinant is a Candidate Key):** Across all five relations, every non-trivial functional dependency has a candidate key as its determinant.

---

## UC 1: Three-Level ANSI-SPARC Architecture & Data Independence

| Level | LedgerLine Implementation | Purpose |
| :--- | :--- | :--- |
| **External Level** (User Views) | `vw_account_summary`, `vw_recent_activity`, `vw_branch_summary`, `vw_active_customers` | Tailors what each staff role sees while hiding sensitive columns or base-table structure. |
| **Conceptual Level** (Logical Schema) | Five normalized InnoDB tables (`Branches`, `Customers`, `Accounts`, `Account_Holders`, `Account_Activity`) with PKs, FKs, `UNIQUE` and `CHECK` constraints | Defines the enterprise-wide data structure, relationships and integrity constraints independently of storage. |
| **Internal Level** (Physical Storage) | InnoDB `.ibd` tablespace files, clustered `PRIMARY KEY` B-tree indexes, secondary indexes backing `UNIQUE` and `FOREIGN KEY` constraints | Controls on-disk layout, page storage and physical access paths. |

- **Logical Data Independence:** Adding the `preferred_contact` column to `Customers` (UC 14) does not break `vw_account_summary`, `vw_active_customers` or any query that explicitly lists the columns it selects.
- **Physical Data Independence:** Adding a secondary index or relocating InnoDB `.ibd` tablespace files changes neither the conceptual five-table schema nor any external view.

---

## UC 2: Database Users & Privilege Profiles

| User / Role | Account | Privileges | Reason |
| :--- | :--- | :--- | :--- |
| **DBA** | Administrative root/DBA account | All tables and views (`SELECT`, `INSERT`, `UPDATE`, `DELETE`, DDL, `GRANT`, `REVOKE`) | Manages schema evolution, backups, integrity rules and user security. |
| **Bank Teller** | `'ll_teller'@'localhost'` | `SELECT` on `Branches`, `Accounts`; `SELECT`, `INSERT` on `Account_Activity` (demonstrates `REVOKE INSERT` in UC 47) | Looks up branch/account details and records counter transactions without altering schema or deleting history. |
| **Branch Manager** | `'ll_manager'@'localhost'` | `SELECT` only on `vw_account_summary`, `vw_branch_summary`, `vw_recent_activity` | Reviews operational and branch KPI summaries without direct access to raw customer PII tables. |
| **Auditor** | `'ll_auditor'@'localhost'` | `SELECT` on all five base tables (`Branches`, `Customers`, `Accounts`, `Account_Holders`, `Account_Activity`) | Independently audits full transaction and ownership trails without write privileges. |
| **Application Developer** | Development/sandbox user (non-production) | Full DML on a separate test copy only | Develops and tests SQL changes in isolation without risking production banking records. |

---

## UC 3 & UC 4: Schema, Instance and Metadata

- **Database Schema (Intension):** The structural definition of a relation, e.g.:
  `Accounts(account_id, account_number, branch_id, account_type, opening_date, balance, account_status)`
- **Database Instance (Extension):** The actual set of tuples present at a specific moment in time. Opening a new account inserts a row into `Accounts`, changing the **instance** without changing the **schema**.
- **Metadata:** "Data about data" stored in the DBMS data dictionary (`INFORMATION_SCHEMA.TABLES`, `INFORMATION_SCHEMA.COLUMNS`, `INFORMATION_SCHEMA.CHECK_CONSTRAINTS`). Adding a new column (UC 14) modifies **metadata**; adding a new customer row modifies only the **instance**.

---

## UC 5: Keys (Super, Candidate, Primary, Alternate)

### `Accounts`
- **Super Keys (examples):** `{account_id}`, `{account_number}`, `{account_id, account_number}`, `{account_id, balance}`, `{account_number, branch_id}`
- **Candidate Keys:** `{account_id}`, `{account_number}`
- **Primary Key:** `account_id`
- **Alternate Key:** `account_number` (enforced via `CONSTRAINT uq_account_number UNIQUE (account_number)`)

### `Customers`
- **Super Keys (examples):** `{customer_id}`, `{email}`, `{customer_id, email}`, `{customer_id, city}`, `{email, phone}`
- **Candidate Keys:** `{customer_id}`, `{email}`
- **Primary Key:** `customer_id`
- **Alternate Key:** `email` (enforced via `CONSTRAINT uq_customer_email UNIQUE (email)`)

**Why `account_id` is chosen as Primary Key over `account_number`:**  
`account_id` is a compact, stable, system-generated 4-byte `INT` (`AUTO_INCREMENT`), keeping foreign keys small in `Account_Holders` and `Account_Activity`. `account_number` is a longer business identifier (`VARCHAR(12)`) that carries external formatting meaning (`LL` + 8 digits) and could require re-formatting in the future, so it is best kept as a `UNIQUE` alternate key.

---

## UC 6: Entities, Entity Strength and Attribute Classification

- **Strong Entities:** `Branches`, `Customers`, `Accounts`, `Account_Activity` (each has its own independent primary key).
- **Associative Entity:** `Account_Holders` (resolves the `M:N` relationship between `Customers` and `Accounts` with composite PK `(account_id, customer_id)` and relationship attributes `holder_role` and `linked_date`).

### Attribute Classification for `Customers`

| Attribute | Classification | Notes |
| :--- | :--- | :--- |
| `customer_id` | Simple, single-valued, key (`PK`) | System-generated integer |
| `full_name` | Simple, single-valued (stored as one column; conceptually could be composite: first + last name) | Stored atomically in 100 chars |
| `date_of_birth` | Simple, single-valued | Used to verify age >= 18 |
| `joined_date` | Simple, single-valued | Registration date |
| `customer_status` | Simple, single-valued | Domain: `{Active, Inactive}` |
| `email` | Simple, single-valued, alternate key (`UK`) | Unique fictional e-mail |
| `city` | Simple, single-valued | City of residence |
| `phone` | Simple, single-valued | Supporting multiple phones per customer would require a separate multi-valued child table |
| `age` | **Derived attribute (not stored)** | Computed from `date_of_birth` and `joined_date` (or `CURDATE()`) |

---

## UC 8: Foreign Keys & Referential Integrity (`ON DELETE RESTRICT`)

| Child Table | Foreign Key Column | References Parent | Delete Rule |
| :--- | :--- | :--- | :--- |
| `Accounts` | `branch_id` | `Branches(branch_id)` | `ON DELETE RESTRICT` |
| `Account_Holders` | `account_id` | `Accounts(account_id)` | `ON DELETE RESTRICT` |
| `Account_Holders` | `customer_id` | `Customers(customer_id)` | `ON DELETE RESTRICT` |
| `Account_Activity` | `account_id` | `Accounts(account_id)` | `ON DELETE RESTRICT` |

**Justification:** Under **BR-11**, account closure sets `account_status = 'Closed'`, and holder/activity history is never erased. Using `ON DELETE CASCADE` would silently wipe out financial audit history if a parent row were deleted. With `ON DELETE RESTRICT`, attempting `DELETE FROM Branches WHERE branch_id = 1` fails with **MySQL Error 1451** (`Cannot delete or update a parent row: a foreign key constraint fails`).

---

## UC 9: Relational Model Terms, Domains & Integrity Constraints

- **Domain:** The set of permitted atomic values for an attribute.
- **Attribute:** A named column of a relation paired with its domain.
- **Tuple:** A single ordered row (record) in a relation.
- **Relation:** A table consisting of a relation schema (heading) and relation instance (set of tuples).
- **`Account_Activity` Metrics:** Degree = **9** attributes; initial cardinality = **149** tuples (150 after UC 19).

### Domains of `Account_Activity`

| Attribute | Domain Definition |
| :--- | :--- |
| `activity_id` | Positive integers (`INT AUTO_INCREMENT`) |
| `account_id` | Existing `account_id` values in `Accounts` |
| `activity_type` | `{'Deposit', 'Withdrawal', 'Fee', 'Interest'}` |
| `amount` | `DECIMAL(12,2)` strictly `> 0.00` |
| `activity_datetime` | Valid `DATETIME` value |
| `reference_code` | Unique non-empty string, length `<= 20` |
| `channel` | `{'Branch', 'ATM', 'Online'}` |
| `activity_status` | `{'Posted', 'Pending', 'Rejected'}` |
| `remarks` | String length `<= 150` or `NULL` |

### Constraint Categories Demonstrated

| Category | LedgerLine Example | MySQL Enforcement & Error |
| :--- | :--- | :--- |
| **Domain Constraint** | `chk_amount CHECK (amount > 0)` | Error `3819` on `amount <= 0` |
| **Key Constraint** | `uq_reference_code UNIQUE (reference_code)` | Error `1062` on duplicate reference code |
| **Entity Integrity** | `pk_account_activity PRIMARY KEY (activity_id)` | Non-null and unique PK (`1048` / `1062`) |
| **Referential Integrity** | `fk_activity_account` (`account_id -> Accounts`) | Error `1452` on missing parent `account_id` |

---

## UC 10: ER-to-Relational Mapping Steps

1. **Map Strong Entities to Relations:** `Branches`, `Customers`, `Accounts`, and `Account_Activity` each become a relational table with all simple attributes.
2. **Omit Derived Attributes:** Customer `age` is excluded from `Customers` because it is derived from `date_of_birth`.
3. **Map `1:M` Relationships:** For `Branches 1:M Accounts`, `branch_id` is placed as a `NOT NULL` foreign key in `Accounts` (reflecting total participation of `Accounts`). For `Accounts 1:M Account_Activity`, `account_id` is placed as a `NOT NULL` foreign key in `Account_Activity`.
4. **Map `M:N` Relationship (`Customers` – `Accounts`):** Create the associative junction relation `Account_Holders` with composite primary key `(account_id, customer_id)`, referencing `Accounts` and `Customers`.
5. **Map Relationship Attributes:** Attach `holder_role` and `linked_date` of the `holds` relationship directly to `Account_Holders`.
6. **Assign Primary and Foreign Keys:** Designate `PK`, `UK`, `FK`, `CHECK` and `ON DELETE RESTRICT` rules across all five final relations:
   - `Branches(branch_id, branch_code, branch_name, city, phone, opened_date)`
   - `Customers(customer_id, full_name, date_of_birth, email, phone, city, customer_status, joined_date)`
   - `Accounts(account_id, account_number, branch_id, account_type, opening_date, balance, account_status)`
   - `Account_Holders(account_id, customer_id, holder_role, linked_date)`
   - `Account_Activity(activity_id, account_id, activity_type, amount, activity_datetime, reference_code, channel, activity_status, remarks)`

---

## UC 12: Union Compatibility & Set Operations

- **Union Compatibility:** Two relations `A` and `B` are union-compatible if they have the **same degree** (number of attributes) and corresponding attributes share **compatible domains**. In UC 12, both `A` (`branch_id` of `Savings` accounts) and `B` (`branch_id` of `Current` accounts) project one `INT` column (`branch_id`).
- **MySQL Version Requirement:** Native `INTERSECT` and `EXCEPT` require **MySQL 8.0.31 or later**. On older MySQL 8.0/5.7 versions, set intersection is written using `INNER JOIN` / `IN` / `EXISTS`, and set difference (`MINUS` in Oracle) is written using `NOT IN` / `NOT EXISTS` / `LEFT JOIN ... IS NULL`.
- **Expected Result for `A - B` (`EXCEPT`):** Branches 1–4 hold both `Savings` and `Current` accounts; Branch 5 (`MI Road Branch`, Jaipur) holds `Savings` accounts and **no** `Current` accounts; Branch 6 holds no accounts. Thus `A - B = {5}`.

---

## UC 53: Non-Trivial Functional Dependencies (FDs)

1. `branch_id -> branch_code, branch_name, city, phone, opened_date`
2. `branch_code -> branch_id`
3. `customer_id -> full_name, date_of_birth, email, phone, city, customer_status, joined_date`
4. `email -> customer_id`
5. `account_id -> account_number, branch_id, account_type, opening_date, balance, account_status`
6. `account_number -> account_id`
7. `(account_id, customer_id) -> holder_role, linked_date`
8. `activity_id -> account_id, activity_type, amount, activity_datetime, reference_code, channel, activity_status, remarks`
9. `reference_code -> activity_id`
10. `branch_id -> branch_name, city`
11. `account_id -> branch_id`
12. `customer_id -> full_name` *(in unnormalized report relation `R`, this is a partial dependency on the composite candidate key `{account_id, customer_id}`)*

**Partial vs. Transitive Dependency:**
- A **partial dependency** occurs when a non-prime attribute depends on a proper subset of a candidate key (e.g. `customer_id -> full_name` when the key is `{account_id, customer_id}`), violating **2NF**.
- A **transitive dependency** occurs when a non-prime attribute depends on a key indirectly through another non-prime attribute: if `branch_name` were stored inside `Accounts`, then `account_id -> branch_id -> branch_name` would be a transitive dependency, violating **3NF**.

---

## UC 54: Attribute Closures & Candidate Keys of Combined Relation `R`

Consider the unnormalized report relation:
`R(account_id, account_number, branch_id, branch_name, branch_city, customer_id, customer_name, holder_role, linked_date)`

With functional dependencies `F`:
- `account_id -> account_number, branch_id`
- `account_number -> account_id`
- `branch_id -> branch_name, branch_city`
- `customer_id -> customer_name`
- `(account_id, customer_id) -> holder_role, linked_date`

### Attribute Closures
- `{account_id}+ = {account_id, account_number, branch_id, branch_name, branch_city}`
- `{account_number}+ = {account_number, account_id, branch_id, branch_name, branch_city}`
- `{branch_id}+ = {branch_id, branch_name, branch_city}`
- `{customer_id}+ = {customer_id, customer_name}`
- `{account_id, customer_id}+ = {account_id, account_number, branch_id, branch_name, branch_city, customer_id, customer_name, holder_role, linked_date}` (all 9 attributes)
- `{account_number, customer_id}+` = all 9 attributes (via `account_number -> account_id`)

### Candidate Keys & Prime Attributes
- **Candidate Keys:** `{account_id, customer_id}` and `{account_number, customer_id}`
- **Prime Attributes:** `account_id`, `account_number`, `customer_id`
- **Non-Prime Attributes:** `branch_id`, `branch_name`, `branch_city`, `customer_name`, `holder_role`, `linked_date`

---

## UC 55: First Normal Form (1NF) Violation & Resolution

### Unnormalized Spreadsheet Row (Repeating Group — NOT in 1NF)

| account_number | account_type | holders | phones |
| :--- | :--- | :--- | :--- |
| `LL10000007` | `Savings` | `'Aarav Mehta; Diya Rao'` | `'9876500001; 9876500002'` |

*(Note: This textbook spreadsheet illustration is **not** stored in the LedgerLine database.)*

### 1NF Tabular Form (Atomic Values, Separate Rows)

| account_number | account_type | full_name | phone | holder_role |
| :--- | :--- | :--- | :--- | :--- |
| `LL10000007` | `Savings` | `Aarav Mehta` | `9876500001` | `Primary` |
| `LL10000007` | `Savings` | `Diya Rao` | `9876500002` | `Joint` |

In LedgerLine's normalized schema, this maps cleanly across `Accounts` (one row for the account), `Customers` (one row per distinct customer with atomic `full_name` and `phone`), and `Account_Holders` (two rows linking the account to each holder with `holder_role = 'Primary'` and `'Joint'`). In Script 02 (UC 55), querying `LL10000003` demonstrates this exact 1NF representation (`Rohan Verma`, `Primary` and `Ishita Bose`, `Joint`).

---

## UC 56: Evaluating `R` Against 2NF, 3NF and BCNF

`R` is in **1NF only**:
- **2NF Fails:** Non-prime attributes depend on proper subsets of the candidate keys `{account_id, customer_id}` and `{account_number, customer_id}`:
  - `account_id -> branch_id` (partial on `{account_id, customer_id}`)
  - `account_number -> branch_id` (partial on `{account_number, customer_id}`)
  - `customer_id -> customer_name` (partial on both candidate keys)
- **3NF Fails:** `branch_id -> branch_name, branch_city` creates the transitive dependency `{account_id, customer_id} -> branch_id -> branch_name, branch_city` (and `account_id -> branch_id -> branch_name, branch_city`).
- **BCNF Fails:** The determinants `account_id`, `account_number`, `branch_id`, and `customer_id` are **not** superkeys of `R`.

---

## UC 57: Step-by-Step Decomposition (1NF -> 2NF -> 3NF -> BCNF)

### Step 1: Decomposition to 2NF (Remove Partial Dependencies)
- `Ra(account_id*, account_number, branch_id, branch_name, branch_city)`
- `Rc(customer_id*, customer_name)`
- `Rh(account_id*, customer_id*, holder_role, linked_date)`

*(Notice `Ra` still violates 3NF because `account_id -> branch_id -> branch_name, branch_city` is a transitive dependency.)*

### Step 2: Decomposition to 3NF (Remove Transitive Dependency)
- `R1(account_id*, account_number, branch_id)`
- `R2(branch_id*, branch_name, branch_city)`
- `R3(customer_id*, customer_name)`
- `R4(account_id*, customer_id*, holder_role, linked_date)`

### Step 3: Check for BCNF
The 3NF decomposition `D = {R1, R2, R3, R4}` is **already in BCNF**:
- In `R1`, both determinants `account_id` and `account_number` are candidate keys of `R1`.
- In `R2`, `branch_id` is the primary key.
- In `R3`, `customer_id` is the primary key.
- In `R4`, `(account_id, customer_id)` is the composite primary key.

### Correspondence to LedgerLine Tables
- `R1` corresponds to **`Accounts`**
- `R2` corresponds to **`Branches`**
- `R3` corresponds to **`Customers`**
- `R4` corresponds to **`Account_Holders`**

---

## UC 58: Lossless-Join Decomposition Proof

Using the binary lossless-join test: a decomposition `(A, B)` is lossless if `(A ∩ B) -> A` or `(A ∩ B) -> B` holds in `F+`.

1. **Step 1 (`R1 ⋈ R2`):**  
   `R1 ∩ R2 = {branch_id}`. Since `branch_id -> branch_name, branch_city` is in `F`, `branch_id` is a superkey of `R2` (`R1 ∩ R2 -> R2`). Therefore `R1 ⋈ R2 = Ra` is **lossless**.
2. **Step 2 (`Ra ⋈ R4`):**  
   `Ra ∩ R4 = {account_id}`. Since `account_id -> account_number, branch_id, branch_name, branch_city`, `account_id` is a superkey of `Ra` (`Ra ∩ R4 -> Ra`). Therefore `Ra ⋈ R4 = Rh'` (accounts with holders and branch details) is **lossless**.
3. **Step 3 (`Rh' ⋈ R3`):**  
   `Rh' ∩ R3 = {customer_id}`. Since `customer_id -> customer_name`, `customer_id` is a superkey of `R3` (`Rh' ∩ R3 -> R3`). Therefore `Rh' ⋈ R3 = R` is **lossless**.

**Lossy Counterexample (Demonstrated in Script 02 UC 58):**  
If `R1(account_id, account_number, branch_id)` were wrongly split into `S1(account_id, branch_id)` and `S2(account_number, branch_id)`, their intersection is `{branch_id}`, which determines neither `account_id` nor `account_number`. Joining `S1 ⋈ S2` on `branch_id` across 5 branches with 8 accounts each produces `5 × (8 × 8) = 320` rows instead of `40` (`280` spurious tuples). Joining `Accounts` with `Branches` on `branch_id`, by contrast, yields exactly `40` rows (`lossless`).

---

## UC 59: Dependency Preservation

| Functional Dependency in `F` | Relation in `D` Holding the FD | Enforced By |
| :--- | :--- | :--- |
| `account_id -> account_number, branch_id` | `R1` (`Accounts`) | `PRIMARY KEY (account_id)` |
| `account_number -> account_id` | `R1` (`Accounts`) | `UNIQUE (account_number)` |
| `branch_id -> branch_name, branch_city` | `R2` (`Branches`) | `PRIMARY KEY (branch_id)` |
| `customer_id -> customer_name` | `R3` (`Customers`) | `PRIMARY KEY (customer_id)` |
| `(account_id, customer_id) -> holder_role, linked_date` | `R4` (`Account_Holders`) | `PRIMARY KEY (account_id, customer_id)` |

Every functional dependency in `F` is contained entirely within a single relation of `D`, so `D` is **dependency-preserving** (no cross-table join is required to validate FDs).

### Counterexample: Lossless but NOT Dependency-Preserving
Consider `R_addr(branch_city, street, pincode)` with `F = { (branch_city, street) -> pincode; pincode -> branch_city }`.  
Decompose `R_addr` into `P1(street, pincode)` and `P2(pincode, branch_city)`:
- **Lossless:** `P1 ∩ P2 = {pincode}`, and `pincode -> branch_city` makes `pincode` a key of `P2`.
- **Not Dependency-Preserving:** `(branch_city, street) -> pincode` is not wholly contained in either `P1` or `P2`, so enforcing it requires joining `P1` and `P2`.

---

## UC 60: Complete BCNF Verification & Anomaly Prevention

| Table | Non-Trivial Functional Dependencies | Candidate Keys | Highest NF |
| :--- | :--- | :--- | :--- |
| `Branches` | `branch_id -> all`; `branch_code -> all` | `{branch_id}`, `{branch_code}` | **BCNF** |
| `Customers` | `customer_id -> all`; `email -> all` | `{customer_id}`, `{email}` | **BCNF** |
| `Accounts` | `account_id -> all`; `account_number -> all` | `{account_id}`, `{account_number}` | **BCNF** |
| `Account_Holders` | `(account_id, customer_id) -> holder_role, linked_date` | `{(account_id, customer_id)}` | **BCNF** |
| `Account_Activity` | `activity_id -> all`; `reference_code -> all` | `{activity_id}`, `{reference_code}` | **BCNF** |

### Why BCNF Prevents Anomalies (If `branch_name` and `branch_city` Were Stored in `Accounts`)

| Anomaly Type | Problem in Unnormalized Design | Resolution in LedgerLine (BCNF) |
| :--- | :--- | :--- |
| **Update Anomaly** | Branch `LLB01` has 8 accounts; renaming Connaught Place Branch would require updating 8 rows (risking inconsistency if one row is missed). | Branch details live in 1 row in `Branches`; renaming requires 1 update. |
| **Insertion Anomaly** | Branch `LLB06` (Park Street Branch, Kolkata) has **0 accounts** and could not even be recorded until an account opened there. | `LLB06` exists cleanly in `Branches` independently of `Accounts` (UC 60 query). |
| **Deletion Anomaly** | Deleting a branch's last remaining account would erase the branch's name, city and code from the database. | Branch records remain intact in `Branches` even if zero accounts exist. |
