-- Services whose cost jumped compared with their own recent average.
-- Checks the day before yesterday, because billing data can arrive late.

WITH settings AS (
  SELECT
    DATE_SUB(CURRENT_DATE(), INTERVAL 2 DAY) AS check_date,
    5 AS min_increase,    -- ignore small absolute changes
    1.5 AS ratio_limit    -- flag at 50% above average
),
daily AS (
  SELECT
    DATE(usage_start_time) AS usage_date,
    service.description AS service,
    currency,
    SUM(cost)
      + SUM(IFNULL((SELECT SUM(c.amount) FROM UNNEST(credits) AS c), 0)) AS net_cost
  FROM `${BILLING_TABLE}`
  WHERE usage_start_time >= TIMESTAMP(DATE_SUB(CURRENT_DATE(), INTERVAL 16 DAY))
    AND usage_start_time < TIMESTAMP(DATE_SUB(CURRENT_DATE(), INTERVAL 1 DAY))
  GROUP BY usage_date, service, currency
),
compared AS (
  SELECT
    service,
    currency,
    SUM(IF(usage_date = check_date, net_cost, 0)) AS cost_on_date,
    -- divide by 14, not by days with data, so a quiet service still counts as zero
    SUM(IF(usage_date < check_date, net_cost, 0)) / 14 AS avg_prev_14_days
  FROM daily
  CROSS JOIN settings
  GROUP BY service, currency
)
SELECT
  check_date,
  service,
  currency,
  ROUND(cost_on_date, 2) AS cost_on_date,
  ROUND(avg_prev_14_days, 2) AS avg_prev_14_days,
  ROUND(SAFE_DIVIDE(cost_on_date, avg_prev_14_days), 2) AS ratio
FROM compared
CROSS JOIN settings
WHERE cost_on_date - avg_prev_14_days >= min_increase
  AND cost_on_date >= avg_prev_14_days * ratio_limit
ORDER BY cost_on_date - avg_prev_14_days DESC;
