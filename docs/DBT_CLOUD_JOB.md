# dbt Cloud Job Configuration

Follow these steps in dbt Cloud to complete Activity 12.

## Prerequisites

- GitHub fork connected to dbt Cloud
- SSO authentication configured per phData AWS environment instructions
- Snowflake credentials with access to `SANDBOX.CLASSIC_MODELS` (source) and write access to `SANDBOX` schemas

## Environment Setup

1. Open your dbt Cloud project linked to this repository.
2. Navigate to **Account Settings → Projects → Environments**.
3. Create or edit the **Development** and **Production** environments:
   - **dbt Version:** 1.7+ (compatible with semantic layer and contracts)
   - **Credentials:** Snowflake SSO or key-pair auth
   - **Database:** `SANDBOX`
   - **Schema:** Your personal schema prefix (e.g. `DBT_JNIEBUHR`)
   - **Warehouse:** Assigned training warehouse
   - **Role:** Assigned Snowflake role

## Job Configuration

1. Navigate to **Deploy → Jobs → Create Job**.
2. Configure the job:

| Setting | Value |
|---|---|
| **Job Name** | `Classic Car Components - Daily Build` |
| **Environment** | Production |
| **Commands** | See below |
| **Schedule** | Daily at 6:00 AM (or manual trigger for capstone) |
| **Run on PR** | Optional — enable for CI validation |

### Job Commands

```bash
dbt deps
dbt build
```

### Generate Documentation (optional second job step)

```bash
dbt docs generate
```

## Notifications

- Enable **email on failure** for the job owner
- Optionally send Slack notifications on failure

## Validation Checklist

After the first successful run:

- [ ] All 22 project models built successfully
- [ ] All 97+ data tests passed
- [ ] `dbt_project_evaluator` tests passed (documentation and test coverage ≥ 75%)
- [ ] Mart tables visible in `SANDBOX.{YOUR_SCHEMA}_DATA_MART`
- [ ] Exposure visible in dbt docs (`classic_car_orders_reporting`)
- [ ] Semantic metrics queryable in MetricFlow / Semantic Layer

## Troubleshooting

| Issue | Resolution |
|---|---|
| Contract enforcement failure | Verify column `data_type` in mart YAML matches Snowflake output types |
| Private model access error | Confirm all models share the `dim_model` group in `models/groups.yml` |
| Semantic layer time spine error | Confirm `stg_date_spine` has `time_spine` and `granularity: day` on `date_day` |
| Source not found | Verify `SANDBOX.CLASSIC_MODELS` tables exist and role has `USAGE` grant |
