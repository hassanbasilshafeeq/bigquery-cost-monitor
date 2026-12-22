-- Estimated query cost by user or service account, with share of the total.

WITH settings AS (
  SELECT 6.25 AS usd_per_tib  -- on-demand rate; check your region
),
by_user AS (
  SELECT
    user_email,
    IF(ENDS_WITH(user_email, 'gserviceaccount.com'), 'service account', 'person') AS account_type,
    COUNT(*) AS queries,
    SUM(total_bytes_billed) AS bytes_billed
  FROM `${PROJECT_ID}`.`region-${REGION}`.INFORMATION_SCHEMA.JOBS_BY_PROJECT
  WHERE creation_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 30 DAY)
    AND job_type = 'QUERY'
    AND (statement_type IS NULL OR statement_type != 'SCRIPT')
  GROUP BY user_email, account_type
)
SELECT
  user_email,
  account_type,
  queries,
  ROUND(bytes_billed / POW(1024, 4), 3) AS tib_billed,
  ROUND(bytes_billed / POW(1024, 4) * usd_per_tib, 2) AS est_cost_usd,
  ROUND(100 * SAFE_DIVIDE(bytes_billed, SUM(bytes_billed) OVER ()), 1) AS pct_of_total
FROM by_user
CROSS JOIN settings
ORDER BY bytes_billed DESC;
