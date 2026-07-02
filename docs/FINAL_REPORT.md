# Classic Car Components — dbt Capstone Final Report

## 1. Project Timeline

| Phase | Activities | Estimated Duration |
|---|---|---|
| **Week 1 — Setup** | Fork repo, configure dbt Cloud + SSO, fix project config | 2 hours |
| **Week 1 — Staging** | Source definitions, 8 staging models, date spine | 4 hours |
| **Week 2 — Intermediate** | Surrogate keys, joins, 5 intermediate models | 4 hours |
| **Week 2 — Marts** | 4 dimensions + 3 facts matching target ERD | 4 hours |
| **Week 3 — Quality** | Tests, contracts, exposure, semantic metrics | 5 hours |
| **Week 3 — Deploy** | `dbt build`, evaluator fixes, dbt Cloud job | 3 hours |
| **Week 4 — Report** | Documentation, DAG screenshots, final review | 2 hours |
| **Total** | | **24 hours** |

---

## 2. Project Scope

### In Scope

- Transform the ClassicModels 3NF source (`SANDBOX.CLASSIC_MODELS`) into a Snowflake star schema
- Order and transaction reporting via `fct_orders` and `fct_payments`
- Inventory optimization support via `fct_products`
- Customer, order, product, and date dimensions
- dbt best practices: staging → intermediate → marts layering
- Packages: `dbt_utils`, `dbt_project_evaluator`
- Semantic layer with 6 business metrics
- Data contracts on all mart models
- Exposure for downstream BI consumption

### Out of Scope

- Employee and office dimension tables (staged but not modeled in marts)
- Real-time inventory feeds or CDC
- BI dashboard build (exposure defines the contract only)
- Product line as a separate snowflake dimension (attributes rolled into `dim_products`)

### Source → Target Mapping

```
CLASSIC_MODELS (3NF)                    DATA_MART (Star Schema)
─────────────────────                   ───────────────────────
CUSTOMERS          ──────────────────►  DIM_CUSTOMERS
ORDERS             ──────────────────►  DIM_ORDERS
PRODUCTS           ──────────────────►  DIM_PRODUCTS
ORDER_DETAILS      ──────────────────►  FCT_ORDERS (line grain)
PAYMENTS           ──────────────────►  FCT_PAYMENTS
PRODUCTS (inventory) ────────────────►  FCT_PRODUCTS
(date spine)       ──────────────────►  DIM_DATE
```

---

## 3. Project Packages

| Package | Version | Purpose |
|---|---|---|
| **dbt-labs/dbt_utils** | 1.1.1 | `date_spine` macro for date dimension; `generate_surrogate_key` for binary PKs; `unique_combination_of_columns` and `expression_is_true` tests |
| **dbt-labs/dbt_project_evaluator** | 0.6.2 | Enforces project best practices: 75% documentation coverage, 75% test coverage, naming conventions, model fanout limits |

### Custom Macros

| Macro | Location | Purpose |
|---|---|---|
| `generate_binary_surrogate_key` | `macros/system/` | Converts natural keys to `BINARY(16)` surrogate keys via MD5 hash |
| `generate_schema_name` | `macros/system/` | Dev/prod schema naming convention |

---

## 4. Team

| Role | Responsibility |
|---|---|
| **Solution Architect** | Source and target ERD design, layer architecture, naming conventions |
| **dbt Developer** | Model implementation, testing, semantic layer, deployment |
| **Business Stakeholders (Classic Car Components)** | Requirements for order reporting and inventory optimization |
| **phData Platform Team** | Snowflake environment, SSO auth, dbt Cloud provisioning |

---

## 5. Reusable Content

The following patterns from this project can be reused across future dimensional modeling engagements:

### Staging Source Pattern
- `_classic_models__sources.yml` — source definition template with column documentation
- `stg_{source}__{table}.sql` — light rename and type cast, no business logic

### Surrogate Key Macro
```sql
{{ generate_binary_surrogate_key(['natural_key_column']) }}
```

### Date Spine Pattern
- `stg_date_spine.sql` using `dbt_utils.date_spine`
- `time_spine` configuration with `granularity: day` for semantic layer compatibility
- `dim_date.sql` with year/quarter/month/week/day attributes

### Intermediate Join Pattern
- Surrogate key generation
- FK resolution across entities before mart materialization

### Mart Contract Pattern
```yaml
config:
  contract:
    enforced: true
columns:
  - name: column_name
    data_type: binary|varchar|float|date|number
```

### Access Control Pattern
- `models/groups.yml` — group definition
- Staging/intermediate: `+access: private`
- Marts: `+access: public` with enforced contracts

### Semantic Layer Template
- `_marts__semantic_models.yml` — semantic models + metric definitions
- `_marts__exposures.yml` — downstream dependency tracking

---

## 6. Hours Estimate

| Task | Hours |
|---|---|
| Project setup and configuration | 2 |
| Sources and staging models (8 tables + date spine) | 4 |
| Intermediate models (5 models with joins and PKs) | 4 |
| Mart models (7 models) | 4 |
| Tests and documentation (97+ tests, 75% coverage) | 3 |
| Exposure, semantic layer, contracts | 3 |
| Build, debug, project evaluator | 2 |
| dbt Cloud job configuration | 1 |
| Final report and review | 1 |
| **Total** | **24** |

---

## 7. Contract Structure

### Access Model

| Layer | Schema | Access | Contract |
|---|---|---|---|
| Staging | `STAGE` | Private | None |
| Intermediate | `INTERMEDIATE` | Private | None |
| Marts | `DATA_MART` | Public | Enforced |

All models belong to the `dim_model` group defined in `models/groups.yml`.

### Mart Contracts (7 models)

Each mart model enforces column names and data types at build time:

| Model | Primary Key | Key Columns |
|---|---|---|
| `dim_customers` | `customer_pk` (binary) | 12 varchar/number/float attributes |
| `dim_orders` | `order_pk` (binary) | required_date, shipped_date, status, comments |
| `dim_products` | `product_pk` (binary) | product_name, line, scale, vendor, description |
| `dim_date` | `date_day` (date) | year, quarter, month, week, day_of_month |
| `fct_orders` | composite: order_pk + product_pk + customer_pk + order_line_number | product_code, quantity, price, order_date |
| `fct_payments` | composite: customer_pk + check_number | payment_date, amount |
| `fct_products` | `product_pk` (binary) | quantity_in_stock, buy_price, msrp, snapshot_date |

### Test Coverage

- **Primary keys:** `unique` + `not_null` on all dimension and fact PK columns
- **Foreign keys:** `relationships` tests from facts to dimensions
- **Business rules:** `accepted_values` on order status, `expression_is_true` on quantity > 0
- **Composite keys:** `unique_combination_of_columns` on multi-column PK facts

### Semantic Metrics (6 defined)

1. `total_order_revenue` — Sum of order line revenue
2. `total_payment_amount` — Sum of payment amounts
3. `order_line_count` — Count of order lines
4. `average_order_line_value` — Revenue per order line (ratio)
5. `total_inventory_value` — Inventory value at buy price
6. `distinct_ordering_customers` — Unique customers with orders

---

## Appendix: Validation Results

Run locally after configuring Snowflake credentials:

```bash
dbt deps
sqlfluff lint models/
dbt build
dbt docs generate && dbt docs serve
```

**Parse validation (completed):** 22 project models, 97 data tests, 8 sources, 1 exposure, 6 metrics, 3 semantic models — all parsed successfully.

**Screenshots to attach:**
- dbt DAG lineage graph
- Successful `dbt build` output
- dbt_project_evaluator test results
- Semantic layer metric definitions in dbt docs
