Welcome to our Dimensional Modeling Best Practices Project!

### Pre-Reqs for this project

This project makes use of a open data set found [here](https://relational.fit.cvut.cz/dataset/ClassicModels). This data set will need to be configured as the source for this project to run. You will also want to configure your Database and Schemas that you want this to run into in the dbt_project.yml file.

Once configuration has been complete you can run the project using:

```bash
dbt deps
dbt build
```

### Project Structure

```
models/
├── staging/
│   ├── classic_models/     # 8 source staging models + sources yml
│   └── stg_date_spine.sql  # Date spine for dim_date
├── intermediate/           # 5 intermediate models with surrogate keys
├── marts/                  # 4 dims + 3 facts + exposure + semantic layer
└── groups.yml              # Access control group definition
```

### Documentation

- [Session History](docs/SESSION_HISTORY.md) — Full implementation history and conversation timeline
- [Final Report](docs/FINAL_REPORT.md) — Capstone deliverable with timeline, scope, and contract structure
- [dbt Cloud Job Setup](docs/DBT_CLOUD_JOB.md) — Instructions for Activity 12


### Resources:
- Learn more about dbt [in the docs](https://docs.getdbt.com/docs/introduction)
- Check out [Discourse](https://discourse.getdbt.com/) for commonly asked questions and answers
- Join the [chat](https://community.getdbt.com/) on Slack for live discussions and support
- Check out [the blog](https://blog.getdbt.com/) for the latest news on dbt's development and best practices
