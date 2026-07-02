---
name: dbt Capstone Build
overview: Build the full Classic Car Components dimensional data model (staging → intermediate → marts) in the forked dbt starter repo, satisfy all 12 capstone activities including tests, exposure, semantic metrics, and contracts, then produce the Final Report using the provided 7-section agenda.
todos:
  - id: fix-config
    content: "Fix dbt_project.yml (dim_model namespace, +access: private on staging/intermediate) and add dbt_utils to packages.yml"
    status: pending
  - id: sources-staging
    content: Create _classic_models__sources.yml and 8 staging models with paired yml docs
    status: pending
  - id: intermediate
    content: Build 5 intermediate models with binary(16) surrogate keys and joins
    status: pending
  - id: marts
    content: Build 7 mart models (4 dims + 3 facts) matching target Snowflake ERD
    status: pending
  - id: date-spine
    content: Create stg_date_spine using dbt_utils and dim_date mart model
    status: pending
  - id: tests
    content: Add PK/FK and additional tests to all models (75% coverage target)
    status: pending
  - id: exposure-semantic
    content: Create exposure and semantic models with 5+ metrics
    status: pending
  - id: contracts
    content: Apply enforced data contracts on all mart models
    status: pending
  - id: build-evaluate
    content: Run sqlfluff lint + dbt build; fix project evaluator failures
    status: pending
  - id: dbt-job
    content: Configure dbt Cloud job (dbt deps && dbt build)
    status: pending
  - id: final-report
    content: Complete Final Report with 7 agenda sections and supporting screenshots
    status: pending
isProject: false
---

# Classic Car Components dbt Capstone Plan

## Current State

The fork at `dbt-capstone-starter-fork` is a **scaffold only** — model folders exist but contain `.gitkeep` files, no SQL yet.

Key existing config in [`dbt_project.yml`](dbt_project.yml):
- Project name: `dim_model` (but model config block incorrectly uses `data_vault:` — **must fix to `dim_model:`**)
- Staging → `SANDBOX.STAGE` (views)
- Intermediate → `SANDBOX.INTERMEDIATE` (tables)
- Marts → `SANDBOX.DATA_MART` (tables)
- `dbt_project_evaluator` requires **75% doc + test coverage**

Packages today: only `dbt_project_evaluator` in [`packages.yml`](packages.yml). Need to add `dbt-labs/dbt_utils`.

---

## Architecture Overview

Transform 8 source tables in `SANDBOX.CLASSIC_MODELS` into a star/snowflake mart:

```mermaid
flowchart TB
  subgraph sources [SANDBOX.CLASSIC_MODELS]
    orders[ORDERS]
    order_details[ORDER_DETAILS]
    customers[CUSTOMERS]
    products[PRODUCTS]
    product_lines[PRODUCT_LINES]
    payments[PAYMENTS]
    employees[EMPLOYEES]
    offices[OFFICES]
  end

  subgraph staging [STAGE - Views]
    stg_orders[stg_classic_models__orders]
    stg_order_details[stg_classic_models__order_details]
    stg_customers[stg_classic_models__customers]
    stg_products[stg_classic_models__products]
    stg_product_lines[stg_classic_models__product_lines]
    stg_payments[stg_classic_models__payments]
    stg_employees[stg_classic_models__employees]
    stg_offices[stg_classic_models__offices]
    stg_date_spine[stg_date_spine]
  end

  subgraph intermediate [INTERMEDIATE - Tables]
    int_customers[int_customers]
    int_products[int_products]
    int_orders[int_orders]
    int_order_details[int_order_details]
    int_payments[int_payments]
  end

  subgraph marts [DATA_MART - Tables]
    dim_customers[dim_customers]
    dim_orders[dim_orders]
    dim_products[dim_products]
    dim_date[dim_date]
    fct_orders[fct_orders]
    fct_payments[fct_payments]
    fct_products[fct_products]
  end

  sources --> staging
  staging --> intermediate
  intermediate --> marts
  stg_date_spine --> dim_date
```

**Note:** `OFFICES` and `EMPLOYEES` are staged (Activity 2 requires all source tables) but do not appear in the target Snowflake ERD — no mart models needed for them. Sales rep info stays as `SALES_REP_EMPLOYEE_NUMBER` on `dim_customers`.

---

## Phase 0: Project Configuration Fixes

Before building models:

1. **Fix [`dbt_project.yml`](dbt_project.yml)** — rename `data_vault:` config block to `dim_model:` to match project name
2. **Add `+access: private`** to staging and intermediate configs; marts remain public (Activity 10)
3. **Update [`packages.yml`](packages.yml)** — add `dbt-labs/dbt_utils` (latest compatible version)
4. Run `dbt deps` to install packages
5. Confirm Snowflake profile targets `SANDBOX` database with your personal schema prefix (via `generate_schema_name` macro in [`macros/system/generate_schema_name.sql`](macros/system/generate_schema_name.sql))

---

## Phase 1: Sources (Activity 1)

Create [`models/staging/classic_models/_classic_models__sources.yml`](models/staging/classic_models/_classic_models__sources.yml):

```yaml
sources:
  - name: classic_models
    database: sandbox
    schema: classic_models
    tables:
      - name: customers
      - name: employees
      - name: offices
      - name: order_details
      - name: orders
      - name: payments
      - name: product_lines
      - name: products
```

Document each source table with descriptions and freshness config where applicable.

---

## Phase 2: Staging Models (Activity 2)

Create **8 staging models** following `stg_classic_models__{table}.sql` + paired `.yml` files.

**Rules:**
- Light transforms only: rename columns to snake_case, cast types, exclude `_sync_date` and large binary columns (e.g. `PRODUCT_LINES.IMAGE`)
- One model per source table
- Lint each file: `sqlfluff lint models/staging/`

| Model | Key columns to retain |
|---|---|
| `stg_classic_models__customers` | customer_number, name fields, address, sales_rep, credit_limit |
| `stg_classic_models__orders` | order_number, dates, status, comments, customer_number |
| `stg_classic_models__order_details` | order_number, product_code, order_line_number, quantity, price |
| `stg_classic_models__products` | product_code, name, line, scale, vendor, description, stock, prices |
| `stg_classic_models__product_lines` | product_line, text_description, html_description |
| `stg_classic_models__payments` | customer_number, check_number, payment_date, amount |
| `stg_classic_models__employees` | employee_number, name, office_code, reports_to, job_title |
| `stg_classic_models__offices` | office_code, city, territory, address fields |

---

## Phase 3: Intermediate Models (Activity 3)

Heavier logic: surrogate keys, joins, business prep. Create paired `.sql` + `.yml` for each.

**Surrogate key pattern** (target ERD uses `binary(16)`):
```sql
TO_BINARY(MD5({{ dbt_utils.generate_surrogate_key(['natural_key_col']) }}), 'HEX') AS customer_pk
```

| Model | Purpose |
|---|---|
| `int_customers` | Generate `customer_pk` from `customer_number`; pass through dim attributes |
| `int_products` | Join `stg_products` + `stg_product_lines`; generate `product_pk` from `product_code` |
| `int_orders` | Generate `order_pk` from `order_number`; pass through dim attributes (required_date, shipped_date, status, comments) |
| `int_order_details` | Join order lines + orders + customers + products; attach all three PKs + line-level measures |
| `int_payments` | Join payments to customers; attach `customer_pk` |

---

## Phase 4: Mart Models (Activity 4)

Materialize final dimensional model matching target ERD:

| Mart | Grain | Source |
|---|---|---|
| `dim_customers` | 1 row per customer | `int_customers` |
| `dim_orders` | 1 row per order | `int_orders` |
| `dim_products` | 1 row per product | `int_products` |
| `dim_date` | 1 row per day | date spine (Phase 5) |
| `fct_orders` | 1 row per order line | `int_order_details` |
| `fct_payments` | 1 row per payment | `int_payments` |
| `fct_products` | 1 row per product (inventory snapshot) | `int_products` |

**`fct_orders` columns:** order_pk, product_pk, customer_pk, order_line_number (composite PK), product_code, quantity_ordered, price_each

**`fct_payments` columns:** customer_pk, check_number (composite PK), payment_date, amount

**`fct_products` columns:** product_pk (PK), quantity_in_stock, buy_price, msrp

---

## Phase 5: Date Spine + dim_date (Activities 5–6)

1. Add `dbt_utils` to [`packages.yml`](packages.yml)
2. Create [`models/staging/stg_date_spine.sql`](models/staging/stg_date_spine.sql) using `dbt_utils.date_spine`:
   - Start/end dates derived from min/max of order and payment dates in staging (or fixed range covering source data, e.g. 2003–2005 for ClassicModels dataset)
   - Already excluded from evaluator via `exclude_paths_from_project: ["/date_spine.sql"]`
3. Create [`models/marts/dim_date.sql`](models/marts/dim_date.sql) with columns matching ERD:
   - `date_day` (PK), `date_year`, `date_quarter`, `date_month`, `date_week`, `date_day_of_month`
4. Document in paired `.yml` files

---

## Phase 6: Tests (Activity 7)

Add to each model's `.yml` file:

**Primary key tests** (all models):
- `unique` + `not_null` on PK column(s)

**Foreign key tests** (relationships):
- `fct_orders.order_pk` → `dim_orders.order_pk`
- `fct_orders.product_pk` → `dim_products.product_pk`
- `fct_orders.customer_pk` → `dim_customers.customer_pk`
- `fct_payments.customer_pk` → `dim_customers.customer_pk`
- `fct_products.product_pk` → `dim_products.product_pk`

**Additional tests** where useful:
- `not_null` on measure columns
- `accepted_values` on `dim_orders.status`
- `dbt_utils.expression_is_true` for `quantity_ordered > 0`

Target: meet evaluator's **75% test coverage** threshold across all models.

---

## Phase 7: Exposure (Activity 8)

Create [`models/marts/_marts__exposures.yml`](models/marts/_marts__exposures.yml):

```yaml
exposures:
  - name: classic_car_orders_reporting
    type: dashboard
    maturity: medium
    depends_on:
      - ref('fct_orders')
      - ref('fct_payments')
      - ref('fct_products')
      - ref('dim_customers')
      - ref('dim_orders')
      - ref('dim_products')
      - ref('dim_date')
    owner:
      name: Classic Car Components Analytics
```

Describe the business use case: order/transaction reporting and inventory optimization.

---

## Phase 8: Semantic Layer Metrics (Activity 9)

Create [`models/marts/_marts__semantic_models.yml`](models/marts/_marts__semantic_models.yml) with at least **5 metrics**:

| Metric | Type | Definition |
|---|---|---|
| `total_order_revenue` | simple / sum | SUM(quantity_ordered * price_each) on fct_orders |
| `total_payment_amount` | simple / sum | SUM(amount) on fct_payments |
| `order_line_count` | simple / count | COUNT of order lines |
| `average_order_line_value` | ratio | total_order_revenue / order_line_count |
| `total_inventory_value` | simple / sum | SUM(quantity_in_stock * buy_price) on fct_products |
| `distinct_ordering_customers` | simple / count_distinct | COUNT(DISTINCT customer_pk) on fct_orders |

Define `semantic_models` for `fct_orders`, `fct_payments`, and `fct_products` with entities, dimensions (join to dims), and the metrics above.

---

## Phase 9: Data Contracts + Access Control (Activity 10)

On **each mart model** `.yml`:
```yaml
models:
  - name: fct_orders
    config:
      contract:
        enforced: true
    columns:
      - name: order_pk
        data_type: binary
      # ... all columns with data_types matching ERD
```

On **staging + intermediate** in [`dbt_project.yml`](dbt_project.yml):
```yaml
staging:
  +access: private
intermediate:
  +access: private
```

Marts remain `+access: public` (default) with enforced contracts.

---

## Phase 10: Build + Project Evaluator (Activity 11)

Run in sequence:
```bash
dbt deps
sqlfluff lint models/
dbt build
```

**Common evaluator failures to watch for:**
- Doc coverage < 75% → add descriptions to every model and column in `.yml`
- Test coverage < 75% → ensure all models have at least PK tests
- Model naming → marts must use `dim_` / `fct_` prefixes in `marts/` folder
- Staging models must not be referenced directly by marts (must go through intermediate)
- Fanout threshold → keep intermediate layer focused

Fix any errors and re-run until `dbt build` passes cleanly.

---

## Phase 11: dbt Cloud Job (Activity 12)

In dbt Cloud (manual UI steps):
1. Connect project to your GitHub fork
2. Set environment variables / SSO auth per phData instructions
3. Create a **Job** with commands: `dbt deps && dbt build`
4. Schedule (e.g. daily) or leave as manual trigger
5. Enable job notifications on failure

---

## Final Report (7-Section Agenda)

Produce a slide deck or document covering:

| Section | Content to Include |
|---|---|
| **1. Project Timeline** | Phases with estimated dates: setup → staging → intermediate → marts → testing → semantic layer → deployment |
| **2. Project Scope** | Source ERD (3NF ClassicModels) → target Snowflake star schema; in-scope: orders, payments, inventory; out-of-scope: employee/office dims |
| **3. Project Packages** | `dbt_project_evaluator` (quality gates), `dbt_utils` (date spine, surrogate keys, expression tests) |
| **4. Team** | Roles: Solution Architect (ERD/design), dbt Developer (you), Business stakeholders (Classic Car Components) |
| **5. Reusable Content** | Staging source pattern, surrogate key macro, date spine, semantic model template, exposure template, contract template |
| **6. Hours Estimate** | Breakdown by phase (e.g. sources/staging: 4h, intermediate: 4h, marts: 4h, tests/docs: 3h, semantic/exposure/contract: 3h, build/debug: 2h, dbt job: 1h) |
| **7. Contract Structure** | Document enforced contracts on 7 mart models; column types, PK/FK constraints; private access on staging/intermediate |

Include screenshots: DAG from `dbt docs generate`, successful `dbt build` output, evaluator results.

---

## File Inventory (New Files to Create)

**Staging (9 SQL + 9 YML + 1 sources YML):**
- `_classic_models__sources.yml`
- 8x `stg_classic_models__*.sql/.yml`
- `stg_date_spine.sql/.yml`

**Intermediate (5 SQL + 5 YML):**
- `int_customers`, `int_products`, `int_orders`, `int_order_details`, `int_payments`

**Marts (7 SQL + 7 YML + 2 meta YML):**
- 4 dims + 3 facts
- `_marts__exposures.yml`, `_marts__semantic_models.yml`

**Config updates:**
- [`dbt_project.yml`](dbt_project.yml), [`packages.yml`](packages.yml)

**Total: ~40 new files + 2 config edits**
