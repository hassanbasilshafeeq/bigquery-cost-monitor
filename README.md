# BigQuery cost monitor

SQL queries, and a small Bash script to run them, that answer three questions about a Google Cloud data warehouse:

1. What are we spending, and on which services?
2. Which queries, users and scheduled jobs are driving it?
3. Did any service suddenly cost more than usual?

It reads two sources that Google Cloud already provides:

| Source | What it tells you |
| --- | --- |
| [Cloud Billing export](https://docs.cloud.google.com/billing/docs/how-to/export-data-bigquery) | Actual cost and credits by project, service and SKU |
| [`INFORMATION_SCHEMA.JOBS_BY_PROJECT`](https://docs.cloud.google.com/bigquery/docs/information-schema-jobs) | Who ran what, and how many bytes were billed |

## Queries

```mermaid
flowchart LR
  A[Cloud Billing export] --> B[Monthly cost by service]
  A --> C[Daily cost spikes]
  D[BigQuery job history] --> E[Most expensive queries]
  D --> F[Repeated queries]
  D --> G[Cost by user]
```

| File | Question it answers |
| --- | --- |
| `sql/01_cost_by_service.sql` | How much did each service cost per month, after credits? |
| `sql/02_most_expensive_queries.sql` | Which single queries billed the most? |
| `sql/03_repeated_queries.sql` | Which cheap-looking queries add up because they run so often? |
| `sql/04_cost_by_user.sql` | Which people and service accounts drive query cost? |
| `sql/05_daily_spike_check.sql` | Did any service cost far more than its recent average? |

## Running it

You need the `bq` command line tool, access to the billing export dataset, and permission to list jobs in the project.

```bash
export PROJECT_ID="my-project"
export REGION="us"                # region of the BigQuery jobs
export BILLING_TABLE="my-project.billing.gcp_billing_export_v1_XXXXXX"

bash scripts/run.sh sql/02_most_expensive_queries.sql
```

`run.sh` fills in the placeholders and does a dry run first, so you can see how much a query will scan before it runs. Add `--yes` to skip the prompt.

## Things to know

- Query costs from `INFORMATION_SCHEMA` are **estimates** for on-demand pricing. The rate is set in the `settings` block at the top of each query. Check the [current price for your region](https://cloud.google.com/bigquery/pricing).
- The estimate does not apply to projects on capacity (slot) pricing.
- Queries on tables with row-level security do not report billed bytes, so they are missing from the totals.
- The billing export is the source of truth. Use the job history to explain a number, not to replace the invoice.

## License

MIT
