-- Queries that look cheap one at a time but add up because they run often.
-- query_hashes.normalized_literals groups queries that differ only in
-- comments, whitespace or literal values such as dates.

WITH settings AS (
  SELECT 6.25 AS usd_per_tib  -- on-demand rate; check your region
)
SELECT
  query_info.query_hashes.normalized_literals AS query_hash,
  COUNT(*) AS runs,
  COUNT(DISTINCT user_email) AS users,
  ROUND(SUM(total_bytes_billed) / POW(1024, 4), 3) AS tib_billed,
  ROUND(SUM(total_bytes_billed) / POW(1024, 4) * ANY_VALUE(usd_per_tib), 2) AS est_cost_usd,
  ROUND(AVG(total_bytes_billed) / POW(1024, 3), 2) AS avg_gib_per_run,
  COUNTIF(cache_hit) AS cache_hits,
  ANY_VALUE(SUBSTR(query, 1, 200)) AS query_preview
FROM `${PROJECT_ID}`.`region-${REGION}`.INFORMATION_SCHEMA.JOBS_BY_PROJECT
CROSS JOIN settings
WHERE creation_time >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 30 DAY)
  AND job_type = 'QUERY'
  AND (statement_type IS NULL OR statement_type != 'SCRIPT')
  AND query_info.query_hashes.normalized_literals IS NOT NULL
GROUP BY query_hash
HAVING runs >= 10
ORDER BY est_cost_usd DESC
LIMIT 25;
