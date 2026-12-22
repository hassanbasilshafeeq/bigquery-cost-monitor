-- The 25 queries that billed the most bytes in the last 30 days.
-- Script parents are excluded, because their child jobs are already counted.

WITH settings AS (
  SELECT 6.25 AS usd_per_tib  -- on-demand rate; check your region
)
SELECT
  job_id,
  user_email,
  creation_time,
  ROUND(total_bytes_billed / POW(1024, 4), 3) AS tib_billed,
  ROUND(total_bytes_billed / POW(1024, 4) * usd_per_tib, 2) AS est_cost_usd,
  ROUND(total_slot_ms / 1000 / 60, 1) AS slot_minutes,
  SUBSTR(query, 1, 200) AS query_preview
FROM `${PROJECT_ID}`.`region-${REGION}`.INFORMATION_SCHEMA.JOBS_BY_PROJECT
CROSS JOIN settings
WHERE creation_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 30 DAY)
  AND job_type = 'QUERY'
  AND (statement_type IS NULL OR statement_type != 'SCRIPT')
  AND total_bytes_billed > 0
ORDER BY total_bytes_billed DESC
LIMIT 25;
