# Classic Car Components dbt Capstone — Session History

**Date:** July 2, 2026  
**Repository:** `dbt-capstone-starter-fork`  
**Project:** phData dbt Capstone — Dimensional Modeling Best Practices

---

## 1. Project Context

Classic Car Components is a supplier of authentic and aftermarket parts for classic cars. phData was engaged to help the business understand orders, transactions, and inventory using a utilitarian dimensional data model built with dbt on Snowflake.

### Business Requirements

- Transform a 3NF source system into a Snowflake star schema
- Support reporting on orders and transactions
- Enable inventory optimization for high-selling products
- Follow dbt best practices: staging → intermediate → marts
- Use packages, exposures, contracts, and the semantic layer

### Source System

- **Database/Schema:** `SANDBOX.CLASSIC_MODELS`
- **Dataset:** [ClassicModels](https://relational.fit.cvut.cz/dataset/ClassicModels)

**8 source tables:**

| Table | Description |
|---|---|
| `OFFICES` | Office location master |
| `EMPLOYEES` | Employee records and hierarchy |
| `CUSTOMERS` | Customer master with sales rep assignment |
| `PAYMENTS` | Customer payment transactions |
| `ORDERS` | Order headers |
| `ORDER_DETAILS` | Order line items |
| `PRODUCTS` | Product catalog and inventory |
| `PRODUCT_LINES` | Product line categories |

All source tables include a `_SYNC_DATE` column (excluded from staging).

### Target Data Model

**Schema:** `SANDBOX.DATA_MART` (via dbt config)

**Dimension tables:**

| Model | Primary Key | Key Attributes |
|---|---|---|
| `DIM_CUSTOMERS` | `CUSTOMER_PK` (binary) | Name, address, sales rep, credit limit |
| `DIM_ORDERS` | `ORDER_PK` (binary) | Required date, shipped date, status, comments |
| `DIM_PRODUCTS` | `PRODUCT_PK` (binary) | Name, line, scale, vendor, description |
| `DIM_DATE` | `DATE_DAY` (date) | Year, quarter, month, week, day of month |

**Fact tables:**

| Model | Grain | Measures |
|---|---|---|
| `FCT_ORDERS` | Order line | quantity_ordered, price_each |
| `FCT_PAYMENTS` | Payment | amount |
| `FCT_PRODUCTS` | Product (inventory snapshot) | quantity_in_stock, buy_price, msrp |

**Note:** `OFFICES` and `EMPLOYEES` are staged but not modeled in marts per target ERD.

---

## 2. Capstone Activities (12 Required Tasks)

| # | Activity | Status |
|---|---|---|
| 1 | Create source file for `SANDBOX.CLASSIC_MODELS` | Done |
| 2 | Create staging model for every source table | Done |
| 3 | Build intermediate datasets | Done |
| 4 | Build data mart datasets | Done |
| 5 | Add `dbt_utils` package | Done |
| 6 | Build date spine and `dim_date` | Done |
| 7 | Apply PK/FK tests to all models | Done (3 staging PK gaps fixed in validation session) |
| 8 | Create exposure | Done |
| 9 | Define 5+ semantic layer metrics | Done (6 metrics) |
| 10 | Data contracts on marts; private access elsewhere | Done |
| 11 | Run `dbt build` and fix evaluator errors | Parse validated; build requires Snowflake creds |
| 12 | Build dbt Cloud job | Documented in `docs/DBT_CLOUD_JOB.md` |

---

## 3. Planning Phase

A detailed implementation plan was created covering:

- Architecture diagram (staging → intermediate → marts)
- 11 implementation phases
- File inventory (~40 new files)
- Final report agenda (7 sections)

### Final Report Agenda

1. Project Timeline  
2. Project Scope  
3. Project Packages  
4. Team  
5. Reusable Content  
6. Hours Estimate  
7. Contract Structure  

Report deliverable: [`docs/FINAL_REPORT.md`](FINAL_REPORT.md)

---

## 4. Implementation Summary

### Phase 0: Configuration Fixes

**Files modified:**

- [`dbt_project.yml`](../dbt_project.yml)
  - Renamed `data_vault:` → `dim_model:` to match project name
  - Added `+access: private` for staging/intermediate
  - Added `+access: public` for marts
  - Added `+group: dim_model` for access control

- [`packages.yml`](../packages.yml)
  - Added `dbt-labs/dbt_utils` v1.1.1

**Files created:**

- [`models/groups.yml`](../models/groups.yml) — Group definition for private model access
- [`macros/system/generate_binary_surrogate_key.sql`](../macros/system/generate_binary_surrogate_key.sql) — MD5 → BINARY(16) surrogate keys

### Phase 1: Sources

- [`models/staging/classic_models/_classic_models__sources.yml`](../models/staging/classic_models/_classic_models__sources.yml)
  - Points to `sandbox.classic_models`
  - Documents all 8 tables with column descriptions

### Phase 2: Staging Models (9 models)

| Model | Source Table |
|---|---|
| `stg_classic_models__customers` | CUSTOMERS |
| `stg_classic_models__employees` | EMPLOYEES |
| `stg_classic_models__offices` | OFFICES |
| `stg_classic_models__order_details` | ORDER_DETAILS |
| `stg_classic_models__orders` | ORDERS |
| `stg_classic_models__payments` | PAYMENTS |
| `stg_classic_models__product_lines` | PRODUCT_LINES |
| `stg_classic_models__products` | PRODUCTS |
| `stg_date_spine` | Generated via `dbt_utils.date_spine` |

Staging rules applied:
- Snake_case column names
- Type casts (FLOAT for monetary fields)
- Excluded `_sync_date` and `PRODUCT_LINES.IMAGE`

### Phase 3: Intermediate Models (5 models)

| Model | Purpose |
|---|---|
| `int_customers` | `customer_pk` from `customer_number` |
| `int_products` | Join products + product_lines; `product_pk` from `product_code` |
| `int_orders` | `order_pk` from `order_number` |
| `int_order_details` | Join lines + orders + customers + products; all PKs attached |
| `int_payments` | Join payments to customers; `customer_pk` attached |

**Surrogate key pattern:**

```sql
{{ generate_binary_surrogate_key(['natural_key_column']) }}
-- Expands to: TO_BINARY(MD5(...), 'HEX')
```

### Phase 4: Mart Models (7 models)

| Model | Type | Source |
|---|---|---|
| `dim_customers` | Dimension | `int_customers` |
| `dim_orders` | Dimension | `int_orders` |
| `dim_products` | Dimension | `int_products` |
| `dim_date` | Dimension | `stg_date_spine` |
| `fct_orders` | Fact | `int_order_details` |
| `fct_payments` | Fact | `int_payments` |
| `fct_products` | Fact | `int_products` |

### Phase 5: Date Spine

- [`models/staging/stg_date_spine.sql`](../models/staging/stg_date_spine.sql) — Range: 2003-01-01 to 2005-12-31
- Configured as MetricFlow time spine with `granularity: day` on `date_day`
- [`models/marts/dim_date.sql`](../models/marts/dim_date.sql) — Calendar attributes

### Phase 6: Tests

99+ data tests including:

- `unique` + `not_null` on all PK columns
- `relationships` FK tests from facts to dimensions
- `dbt_utils.unique_combination_of_columns` on composite PK facts
- `dbt_utils.expression_is_true` for `quantity_ordered > 0`
- `accepted_values` on `dim_orders.status`

### Phase 7: Exposure

- [`models/marts/_marts__exposures.yml`](../models/marts/_marts__exposures.yml)
- Name: `classic_car_orders_reporting`
- Type: dashboard
- Depends on all 7 mart models

### Phase 8: Semantic Layer

- [`models/marts/_marts__semantic_models.yml`](../models/marts/_marts__semantic_models.yml)

**3 semantic models:** `fct_orders_semantic`, `fct_payments_semantic`, `fct_products_semantic`

**6 metrics:**

| Metric | Type | Definition |
|---|---|---|
| `total_order_revenue` | simple | SUM(quantity_ordered × price_each) |
| `total_payment_amount` | simple | SUM(amount) |
| `order_line_count` | simple | COUNT of order lines |
| `average_order_line_value` | ratio | total_order_revenue / order_line_count |
| `total_inventory_value` | simple | SUM(quantity_in_stock × buy_price) |
| `distinct_ordering_customers` | count_distinct | Unique customers with orders |

### Phase 9: Data Contracts

All 7 mart models have `contract: enforced: true` with column `data_type` definitions matching the target ERD.

Access model:
- Staging + Intermediate: `+access: private` (via `dim_model` group)
- Marts: `+access: public` with enforced contracts

---

## 5. Key Implementation Decisions

### Design Extensions (not on target ERD)

Two columns were added to support semantic layer time dimensions:

| Column | Model | Reason |
|---|---|---|
| `order_date` | `fct_orders`, `int_order_details` | Required for MetricFlow aggregation time dimension on order metrics |
| `snapshot_date` | `fct_products` | Required for inventory snapshot time dimension (`CURRENT_DATE()`) |

### Issues Encountered and Resolved

| Issue | Resolution |
|---|---|
| `dbt_project.yml` used `data_vault:` instead of `dim_model:` | Renamed config block |
| Private models blocked mart references | Created `models/groups.yml` with `dim_model` group; all models assigned to group |
| Semantic layer required time spine | Added `time_spine` config and `granularity: day` on `stg_date_spine.date_day` |
| Measures missing aggregation time dimension | Added `order_date` and `snapshot_date` to fact models |
| `dbt parse` failed on groups in `dbt_project.yml` | Moved group definition to `models/groups.yml` |

---

## 6. Validation Results

### Completed Locally

```text
dbt deps     — Success (dbt_utils + dbt_project_evaluator installed)
dbt parse    — Success
dbt list     — 21 project models identified
```

**Parse output:**

- 21 project models
- 99 data tests
- 8 sources
- 1 exposure
- 6 metrics
- 3 semantic models

### Blocked (Requires Snowflake Credentials)

```text
dbt compile  — Failed: placeholder Snowflake account
dbt build    — Not run (no Snowflake connection)
sqlfluff lint — Failed: dbt templater requires DB connection
```

### Commands to Run After Credential Setup

```bash
dbt deps
sqlfluff lint models/
dbt build
dbt docs generate && dbt docs serve
```

---

## 7. File Inventory

### New/Modified Files (46 model files + config + docs)

```
models/
├── groups.yml
├── staging/
│   ├── stg_date_spine.sql + .yml
│   └── classic_models/
│       ├── _classic_models__sources.yml
│       └── 8× stg_classic_models__*.sql + .yml
├── intermediate/
│   └── 5× int_*.sql + .yml
└── marts/
    ├── 7× dim_*/fct_*.sql + .yml
    ├── _marts__exposures.yml
    └── _marts__semantic_models.yml

macros/system/
└── generate_binary_surrogate_key.sql

docs/
├── FINAL_REPORT.md
├── DBT_CLOUD_JOB.md
└── SESSION_HISTORY.md (this file)

dbt_project.yml (modified)
packages.yml (modified)
README.md (updated)
```

---

## 8. Architecture Diagram

```
SANDBOX.CLASSIC_MODELS (3NF Source)
         │
         ▼
┌─────────────────────────────────────┐
│  STAGING (views, private)           │
│  stg_classic_models__* (8 tables)   │
│  stg_date_spine                     │
└─────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────┐
│  INTERMEDIATE (tables, private)     │
│  int_customers, int_products        │
│  int_orders, int_order_details      │
│  int_payments                       │
└─────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────┐
│  MARTS (tables, public + contracts) │
│  dim_customers, dim_orders          │
│  dim_products, dim_date             │
│  fct_orders, fct_payments           │
│  fct_products                       │
└─────────────────────────────────────┘
         │
         ▼
   Exposure: classic_car_orders_reporting
   Semantic Layer: 6 metrics
```

---

## 9. Remaining Next Steps

1. **Configure Snowflake profile** — Update `~/.dbt/profiles.yml` with phData SSO (`authenticator: externalbrowser`); reply "profile ready" when done
2. **Run full pipeline** — `dbt debug` → `sqlfluff lint models/` → `dbt build`
3. **Fix any evaluator failures** — Ensure doc/test coverage ≥ 75%
4. **Create dbt Cloud job** — Follow [`DBT_CLOUD_JOB.md`](DBT_CLOUD_JOB.md); job name: `Classic Car Components - Daily Build`
5. **Capture screenshots** — DAG, build output, evaluator results for [`FINAL_REPORT.md`](FINAL_REPORT.md) appendix
6. **Complete slide deck** — Use [`FINAL_REPORT.md`](FINAL_REPORT.md) as content source for Google Slides template

---

## 10. Conversation Timeline

| Step | Action |
|---|---|
| 1 | User shared capstone project overview, source ERD (ClassicModels 3NF) |
| 2 | User shared target Snowflake ERD (star schema with binary PKs) |
| 3 | User shared staging/intermediate/marts folder structure example |
| 4 | User shared 12 capstone activities and setup instructions |
| 5 | User shared Final Report template link (Google Slides — auth required) |
| 6 | User provided Final Report agenda (7 sections) |
| 7 | Plan created and approved |
| 8 | Full implementation executed across all 11 todos |
| 9 | User requested session history saved to file (this document) |
| 10 | User requested validation of all 12 capstone activities as a dbt expert |
| 11 | Validation plan created (`plan/dbt_capstone_validation_5d4d189c.plan.md`) |
| 12 | User confirmed Activity 10 interpretation: contracts on all public marts per dbt Mesh |
| 13 | User requested plan implementation; staging PK test gaps remediated |
| 14 | `dbt deps` succeeded; `dbt build` and `sqlfluff lint` blocked on Snowflake creds |
| 15 | User requested this chat history be saved (this update) |
| 16 | User assigned 3 deployment todos from validation plan: `run-dbt-build`, `create-cloud-job`, `capture-artifacts` |
| 17 | Runtime validation re-attempted; blocked on placeholder `~/.dbt/profiles.yml`; user chose to update SSO profile manually |
| 18 | User requested chat history saved again (this update) |

---

## 11. Validation Session (July 2, 2026)

### Request

User asked for expert validation of prior capstone work against all 12 required activities, with a remediation plan for any gaps.

### Validation Verdict

| Activity | Status | Notes |
|---|---|---|
| 1. Sources | **Complete** | 8 tables in `_classic_models__sources.yml` → `SANDBOX.CLASSIC_MODELS` |
| 2. Staging models | **Complete** | 8/8 source tables + date spine; light transforms only; 100% YAML docs |
| 3. Intermediate models | **Complete** | 5 models with joins/surrogate keys |
| 4. Mart models | **Complete** | 4 dims + 3 facts; tables in `data_mart` |
| 5. dbt_utils | **Complete** | v1.1.1 in `packages.yml` |
| 6. Date spine + dim_date | **Complete** | `stg_date_spine` → `dim_date` with time spine config |
| 7. Tests (PK/FK) | **Complete** | Gaps fixed during this session (see below) |
| 8. Exposure | **Complete** | `classic_car_orders_reporting` references all 7 marts |
| 9. Semantic metrics | **Complete** | 6 metrics across 3 semantic models |
| 10. Contracts + access | **Complete** | All public marts contracted; staging/intermediate private |
| 11. dbt build + evaluator | **Not verified** | Config present; build blocked on Snowflake credentials |
| 12. dbt Cloud job | **Documented** | `docs/DBT_CLOUD_JOB.md` complete; job creation is manual |

**Score:** 10/12 complete in-repo; Activities 11–12 require Snowflake/dbt Cloud execution.

### Activity 10 Clarification

User confirmed contracts should apply to **all public mart models** (`dim_*` + `fct_*`), aligned with [dbt model contracts guidance](https://docs.getdbt.com/docs/collaborate/govern/model-contracts): define contracts for public models relied on downstream. The activity wording "final Data Model" refers to the public mart layer, not a single table.

### Remediation Applied This Session

**Activity 7 — staging PK test gaps fixed:**

| File | Change |
|---|---|
| `models/staging/classic_models/stg_classic_models__order_details.yml` | Added composite `dbt_utils.unique_combination_of_columns` on `(order_number, product_code, order_line_number)` |
| `models/staging/classic_models/stg_classic_models__payments.yml` | Added composite unique on `(customer_number, check_number)` |
| `models/staging/classic_models/stg_classic_models__product_lines.yml` | Added `unique` test on `product_line` (alongside existing `not_null`) |

### Runtime Validation Attempts

```text
dbt deps        — Success (dbt_utils v1.1.1 + dbt_project_evaluator v0.6.2)
dbt build       — Failed: placeholder Snowflake account (404 on login-request)
sqlfluff lint   — Failed: dbt templater requires live DB connection
```

**Error observed:**

```text
290404 (08001): 404 Not Found: post placeholder.snowflakecomputing.com:443/session/v1/login-request
```

**Parse-time inventory (from failed build attempt):**

- 59 models (includes package/evaluator models)
- 22 project SQL models
- 102 data tests (up from 99 after PK test additions)
- 8 sources, 1 exposure, 6 metrics, 3 semantic models

### Remaining Plan Todos

| Todo | Status | Blocker |
|---|---|---|
| Fix staging PK tests | **Done** | — |
| Run `dbt deps`, sqlfluff lint, `dbt build` | **Blocked** | Snowflake profile uses placeholder account |
| Create dbt Cloud job | **Manual** | Requires dbt Cloud UI per `docs/DBT_CLOUD_JOB.md` |
| Capture artifacts + update FINAL_REPORT | **Pending** | Requires successful `dbt build` for screenshots |

### Commands After Credential Setup

```bash
dbt deps
sqlfluff lint models/
dbt build
dbt docs generate && dbt docs serve
```

Then create the dbt Cloud job per [`docs/DBT_CLOUD_JOB.md`](DBT_CLOUD_JOB.md) and capture DAG/build/evaluator screenshots for the final report appendix.

---

## 12. Deployment Session (July 2, 2026 — Afternoon)

### Request

User assigned the three remaining validation-plan todos for runtime verification and deployment:

| Todo ID | Task |
|---|---|
| `run-dbt-build` | Run `dbt deps`, `sqlfluff lint`, and `dbt build` against Snowflake; fix evaluator/test failures |
| `create-cloud-job` | Create dbt Cloud job per `docs/DBT_CLOUD_JOB.md` and confirm first green run |
| `capture-artifacts` | Capture build/evaluator screenshots and update `FINAL_REPORT.md` validation appendix |

### Work Attempted

**Environment checked:**

- dbt Core 1.11.12 with snowflake adapter 1.11.6
- sqlfluff installed at `/opt/homebrew/Caskroom/miniconda/base/bin/sqlfluff`
- `~/.dbt/profiles.yml` present but all connection fields set to `"placeholder"`
- Git remote: `https://bitbucket.org/phdata/dbt-capstone-starter.git`

**Commands run:**

| Command | Result |
|---|---|
| `dbt deps` | **Success** — `dbt_utils` v1.1.1 + `dbt_project_evaluator` v0.6.2 installed |
| `dbt debug` | **Failed** — `404 Not Found: post placeholder.snowflakecomputing.com` |
| `dbt compile` | **Failed** — same Snowflake connection error |
| `dbt compile --no-introspect` | **Failed** — same Snowflake connection error |
| `dbt docs generate` | **Failed** — same Snowflake connection error |
| `sqlfluff lint models/` | **Failed** — dbt templater compiled project but could not connect to DB |
| `dbt ls --resource-type model` | **Success** (parse-only) — 59 total models including evaluator package models |
| `dbt parse` | **Success** — manifest written to `target/manifest.json` |

**Parse-time inventory (confirmed this session):**

- 59 models (22 project + evaluator/package models)
- 102 data tests
- 8 sources, 1 exposure, 6 metrics, 3 semantic models

### Credential Blocker

All Snowflake-dependent commands failed because `~/.dbt/profiles.yml` still contains:

```yaml
account: placeholder
user: placeholder
password: placeholder
role: placeholder
warehouse: placeholder
```

User was prompted via interactive question and selected: **"I'll update `~/.dbt/profiles.yml` now with my phData SSO credentials — retry after I confirm."**

Recommended SSO profile format provided:

```yaml
default:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: <your_account_identifier>
      user: <your_email@phdata.com>
      authenticator: externalbrowser
      role: <your_snowflake_role>
      database: sandbox
      warehouse: <your_training_warehouse>
      schema: DBT_JNIEBUHR
      threads: 1
```

### Todo Status at End of Session

| Todo | Status | Blocker |
|---|---|---|
| `run-dbt-build` | **In progress / blocked** | Placeholder Snowflake profile |
| `create-cloud-job` | **Pending** | Requires Snowflake-backed dbt Cloud environment |
| `capture-artifacts` | **Pending** | Requires successful `dbt build` for screenshots |

### Next Action

User replies **"profile ready"** after updating `~/.dbt/profiles.yml`, then agent resumes:

```bash
dbt debug
sqlfluff lint models/
dbt build
```

Followed by dbt Cloud job creation per `docs/DBT_CLOUD_JOB.md` and `FINAL_REPORT.md` appendix updates.

Alternative: user provides dbt Cloud project URL or API token to skip local build and run validation in Cloud only.

---

## 13. Related Documentation

- [Final Report](FINAL_REPORT.md) — Capstone deliverable with timeline, scope, contracts
- [dbt Cloud Job Setup](DBT_CLOUD_JOB.md) — Activity 12 instructions
- [Validation Plan](../plan/dbt_capstone_validation_5d4d189c.plan.md) — Activity-by-activity validation report and remediation plan
- [README](../README.md) — Project overview and quick start
