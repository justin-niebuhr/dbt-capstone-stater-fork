---
name: dbt Capstone Validation
overview: Validation of the forked dbt capstone project against all 12 activities. Activities 1–6 and 8–10 are substantially complete and align with dbt Mesh governance patterns. Activity 7 has minor staging test gaps. Activities 11–12 are configured/documented but require Snowflake execution to fully verify.
todos:
  - id: fix-staging-pk-tests
    content: Add missing PK uniqueness tests to 3 staging YAML files (order_details, payments, product_lines)
    status: pending
  - id: run-dbt-build
    content: Run dbt deps, sqlfluff lint, and dbt build against Snowflake; fix any evaluator/test failures
    status: pending
  - id: create-cloud-job
    content: Create dbt Cloud job per docs/DBT_CLOUD_JOB.md and confirm first green run
    status: pending
  - id: capture-artifacts
    content: Capture build/evaluator screenshots and update FINAL_REPORT.md validation appendix
    status: pending
isProject: false
---

# dbt Capstone Validation Report

## Overall Verdict

| Activity | Status | Summary |
|----------|--------|---------|
| 1. Sources | **Complete** | 8 tables in [`_classic_models__sources.yml`](models/staging/classic_models/_classic_models__sources.yml) → `SANDBOX.CLASSIC_MODELS` |
| 2. Staging models | **Complete** | 8/8 source tables + date spine; light transforms only; 100% YAML docs |
| 3. Intermediate models | **Complete** | 5 models with joins/surrogate keys; 100% YAML docs |
| 4. Mart models | **Complete** | 4 dims + 3 facts; materialized as tables in `data_mart` |
| 5. dbt_utils | **Complete** | v1.1.1 in [`packages.yml`](packages.yml) |
| 6. Date spine + dim_date | **Complete** | [`stg_date_spine.sql`](models/staging/stg_date_spine.sql) → [`dim_date.sql`](models/marts/dim_date.sql) |
| 7. Tests (PK/FK) | **Mostly complete** | All marts/intermediate covered; 3 staging models missing PK uniqueness |
| 8. Exposure | **Complete** | [`classic_car_orders_reporting`](models/marts/_marts__exposures.yml) references all 7 marts |
| 9. Semantic metrics | **Complete** | 6 metrics across 3 semantic models (exceeds minimum of 5) |
| 10. Contracts + access | **Complete** | Aligns with dbt Mesh governance (see below) |
| 11. dbt build + evaluator | **Not verified** | Config present; no green `dbt build` run in repo |
| 12. dbt Cloud job | **Documented only** | [`docs/DBT_CLOUD_JOB.md`](docs/DBT_CLOUD_JOB.md) complete; job not provable from repo |

**Score: 9/12 fully complete in-repo, 1 partial (tests), 2 require runtime verification.**

---

## Activity-by-Activity Detail

### Activity 1 — Sources (PASS)

[`models/staging/classic_models/_classic_models__sources.yml`](models/staging/classic_models/_classic_models__sources.yml) defines source `classic_models` with `database: sandbox`, `schema: classic_models` (resolves to `SANDBOX.CLASSIC_MODELS` in Snowflake).

**8 tables:** customers, employees, offices, order_details, orders, payments, product_lines, products.

Naming convention `_classic_models__sources.yml` is correct.

---

### Activity 2 — Staging Models (PASS)

All 8 source tables have 1:1 staging models following `stg_classic_models__{table}` in [`models/staging/classic_models/`](models/staging/classic_models/).

Each model follows the expected pattern: `source` CTE → `renamed` CTE with column selection and light type casts only. No joins, aggregations, or unions found.

Every staging model has a paired `.yml` with model and column descriptions. Several also include PK tests (`unique` + `not_null`).

---

### Activity 3 — Intermediate Models (PASS)

5 models in [`models/intermediate/`](models/intermediate/):

```mermaid
flowchart LR
  subgraph staging [Staging]
    stgCustomers[stg_customers]
    stgOrders[stg_orders]
    stgProducts[stg_products]
    stgProductLines[stg_product_lines]
    stgOrderDetails[stg_order_details]
    stgPayments[stg_payments]
  end
  subgraph intermediate [Intermediate]
    intCustomers[int_customers]
    intOrders[int_orders]
    intProducts[int_products]
    intOrderDetails[int_order_details]
    intPayments[int_payments]
  end
  stgCustomers --> intCustomers
  stgOrders --> intOrders
  stgProducts --> intProducts
  stgProductLines --> intProducts
  stgOrderDetails --> intOrderDetails
  stgOrders --> intOrderDetails
  intCustomers --> intOrderDetails
  intProducts --> intOrderDetails
  stgPayments --> intPayments
  intCustomers --> intPayments
```

- **Joins present:** `int_products` (LEFT JOIN product_lines), `int_order_details` (3× INNER JOIN), `int_payments` (INNER JOIN customers)
- **Surrogate keys:** via [`generate_binary_surrogate_key`](macros/system/generate_binary_surrogate_key.sql) macro
- **Materialization:** tables in `intermediate` schema, `access: private` per [`dbt_project.yml`](dbt_project.yml)
- **Minor note:** `int_customers` and `int_orders` are thin (surrogate key only, no joins) — acceptable but minimal

---

### Activity 4 — Mart Models (PASS)

7 marts in [`models/marts/`](models/marts/):

| Type | Models |
|------|--------|
| Dimensions | `dim_customers`, `dim_orders`, `dim_products`, `dim_date` |
| Facts | `fct_orders`, `fct_payments`, `fct_products` |

All materialized as **tables** in `SANDBOX.data_mart` with `access: public`. 6/7 marts consume intermediate models; `dim_date` intentionally refs `stg_date_spine` directly (excluded from evaluator via `exclude_paths_from_project`).

---

### Activity 5 — dbt_utils (PASS)

[`packages.yml`](packages.yml): `dbt-labs/dbt_utils` v1.1.1 with lock file. Used in date spine, composite uniqueness tests, and surrogate key generation.

---

### Activity 6 — Date Spine + Date Dimension (PASS)

- [`stg_date_spine.sql`](models/staging/stg_date_spine.sql): uses `dbt_utils.date_spine()` (2003-01-01 to 2005-12-31)
- [`stg_date_spine.yml`](models/staging/stg_date_spine.yml): `time_spine` config with `granularity: day`
- [`dim_date.sql`](models/marts/dim_date.sql): derives year, quarter, month, week, day_of_month
- Both models fully documented in YAML

---

### Activity 7 — Tests (PARTIAL)

**Strong coverage:**
- All 7 marts: PK tests + FK `relationships` where applicable
- `int_order_details`: composite unique + 3 FK relationships
- `int_payments`: composite unique + 1 FK relationship
- 5/8 classic_models staging models: full PK tests

**Gaps — 3 staging models missing PK uniqueness:**

| Model | Current tests | Missing |
|-------|--------------|---------|
| [`stg_classic_models__order_details.yml`](models/staging/classic_models/stg_classic_models__order_details.yml) | `not_null` on 3 cols | Composite `unique` on `(order_number, product_code, order_line_number)` |
| [`stg_classic_models__payments.yml`](models/staging/classic_models/stg_classic_models__payments.yml) | `not_null` on 2 cols | Composite `unique` on `(customer_number, check_number)` |
| [`stg_classic_models__product_lines.yml`](models/staging/classic_models/stg_classic_models__product_lines.yml) | `not_null` on `product_line` | `unique` on `product_line` |

**Optional enhancements (not blockers):**
- Staging-layer FK `relationships` (e.g., orders → customers)
- Date FK tests on fact date columns → `dim_date.date_day`

Evaluator target is 75% test coverage in [`dbt_project.yml`](dbt_project.yml) — likely met, but the 3 staging gaps are the weakest area against the "all models should have at least PK/FK tests" requirement.

---

### Activity 8 — Exposure (PASS)

[`_marts__exposures.yml`](models/marts/_marts__exposures.yml): `classic_car_orders_reporting` dashboard exposure with owner, description, and `depends_on` all 7 marts.

---

### Activity 9 — Semantic Layer Metrics (PASS)

[`_marts__semantic_models.yml`](models/marts/_marts__semantic_models.yml):

- **3 semantic models:** `fct_orders_semantic`, `fct_payments_semantic`, `fct_products_semantic`
- **6 metrics** (exceeds minimum of 5):
  1. `total_order_revenue`
  2. `total_payment_amount`
  3. `order_line_count`
  4. `average_order_line_value` (ratio)
  5. `total_inventory_value`
  6. `distinct_ordering_customers`

---

### Activity 10 — Data Contracts + Access (PASS)

Per [dbt model contracts docs](https://docs.getdbt.com/docs/collaborate/govern/model-contracts): *"We recommend defining contracts for public models that are being relied on downstream."*

Your implementation matches dbt Mesh governance:

| Layer | Access | Contract |
|-------|--------|----------|
| Staging | `private` | None |
| Intermediate | `private` | None |
| Marts (7 models) | `public` | `contract.enforced: true` + `data_type` on all columns |

The activity wording "final Data Model" (singular) refers to the **public mart layer** as the downstream-facing product — not a single table. Contracts on all 7 public marts is the correct dbt Mesh pattern. Group ownership is set via [`models/groups.yml`](models/groups.yml).

---

### Activity 11 — dbt build + Project Evaluator (NOT VERIFIED)

**In-repo setup is complete:**
- `dbt_project_evaluator` v0.6.2 in packages
- Evaluator vars configured (75% doc/test targets, mart prefixes, date spine exclusion)
- `.sqlfluff` config present for linting
- 22 SQL models with 100% YAML documentation

**Not yet executed:**
- `dbt deps` (packages not committed; `dbt_packages/` gitignored)
- `sqlfluff lint models/` — no evidence of a successful run
- `dbt build` — blocked on Snowflake credentials; no green run documented
- Evaluator tests run as part of `dbt build` — pass/fail unknown

**Potential evaluator risks to watch during build:**
- `dim_date` direct staging ref (mitigated by `exclude_paths_from_project`)
- Thin intermediate models (`int_customers`, `int_orders`) may trigger fanout or layering warnings

---

### Activity 12 — dbt Cloud Job (DOCUMENTED ONLY)

[`docs/DBT_CLOUD_JOB.md`](docs/DBT_CLOUD_JOB.md) is thorough: environment setup, job name, `dbt deps && dbt build` commands, schedule, notifications, validation checklist, troubleshooting.

Validation checklist items are **unchecked** — the actual Cloud job creation and first successful run cannot be verified from the repo alone.

---

## Recommended Remediation (Priority Order)

### 1. Fix Activity 7 staging PK gaps (quick, in-repo)

Add to the 3 staging YAML files:

```yaml
# stg_classic_models__order_details.yml — model-level test
data_tests:
  - dbt_utils.unique_combination_of_columns:
      combination_of_columns: [order_number, product_code, order_line_number]

# stg_classic_models__payments.yml — model-level test
data_tests:
  - dbt_utils.unique_combination_of_columns:
      combination_of_columns: [customer_number, check_number]

# stg_classic_models__product_lines.yml — column test
# on product_line column:
data_tests:
  - unique
  - not_null
```

### 2. Execute Activity 11 (requires Snowflake)

```bash
dbt deps
sqlfluff lint models/
dbt build
```

Fix any contract enforcement, evaluator, or test failures. Capture build output and evaluator results for the final report.

### 3. Complete Activity 12 (requires dbt Cloud UI)

Follow [`docs/DBT_CLOUD_JOB.md`](docs/DBT_CLOUD_JOB.md) to create the job, run it, and check off the validation checklist.

### 4. Optional polish

- Run `sqlfluff fix models/` if lint finds formatting issues
- Add date FK tests on fact date columns
- Capture DAG/build/evaluator screenshots for [`docs/FINAL_REPORT.md`](docs/FINAL_REPORT.md)
- Update stale todos in [`plan/dbt_capstone_build_19967d84.plan.md`](plan/dbt_capstone_build_19967d84.plan.md)

---

## Architecture Summary

```mermaid
flowchart TB
  subgraph sources [SANDBOX.CLASSIC_MODELS]
    srcTables[8 source tables]
  end
  subgraph stage [stage schema - private views]
    stgModels[8 stg_classic_models__*]
    stgDateSpine[stg_date_spine]
  end
  subgraph inter [intermediate schema - private tables]
    intModels[5 int_* models]
  end
  subgraph mart [data_mart schema - public tables with contracts]
    dims[4 dim_* models]
    facts[3 fct_* models]
  end
  subgraph downstream [Downstream]
    exposure[classic_car_orders_reporting exposure]
    metrics[6 semantic metrics]
  end
  srcTables --> stgModels
  stgModels --> intModels
  stgDateSpine --> dims
  intModels --> dims
  intModels --> facts
  dims --> facts
  dims --> exposure
  facts --> exposure
  facts --> metrics
```
