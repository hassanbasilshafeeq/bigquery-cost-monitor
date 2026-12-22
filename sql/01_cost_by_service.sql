-- Monthly cost by service, after credits.
-- Source: Cloud Billing standard usage cost export.
SELECT
  invoice.month AS invoice_month,
  service.description AS service,
  currency,
  ROUND(SUM(cost), 2) AS gross_cost,
  ROUND(SUM(IFNULL((SELECT SUM(c.amount) FROM UNNEST(credits) AS c), 0)), 2) AS credits,
  ROUND(
    SUM(cost)
    + SUM(IFNULL((SELECT SUM(c.amount) FROM UNNEST(credits) AS c), 0)),
    2
  ) AS net_cost
FROM `${BILLING_TABLE}`
WHERE usage_start_time >= TIMESTAMP(DATE_SUB(DATE_TRUNC(CURRENT_DATE(), MONTH), INTERVAL 5 MONTH))
GROUP BY invoice_month, service, currency
HAVING net_cost != 0
ORDER BY invoice_month DESC, net_cost DESC;
