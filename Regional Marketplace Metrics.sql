-- ============================================================
-- Regional Marketplace Metrics — Trailing 6-Month Summary
-- ============================================================
-- Purpose: Computes monthly marketplace health metrics (unique supply/
-- demand participants, first-time participants, transaction volume,
-- gross revenue) for a target region, over a trailing 6-month window.
--
-- Table/column names below are generic placeholders — this is a
-- sanitized version of a production query, shared to demonstrate
-- SQL structure and technique only. No proprietary schema, table,
-- or column names are used.
-- ============================================================

WITH
  geographies AS (
    SELECT DISTINCT
      geo_id,
      country_name,
      sub_region
    FROM
      warehouse.dim_geography
    WHERE
      sub_region = 'TARGET_REGION'  -- e.g. a defined multi-country region
  ),
  monthly_metrics AS (
    SELECT
      g.country_name,
      DATE_TRUNC('month', DATE(t.event_date)) AS date_month,
      COUNT(DISTINCT t.supply_id) AS total_unique_supply,
      COUNT(DISTINCT t.demand_id) AS total_unique_demand,
      COUNT(t.transaction_id) AS total_transactions,
      COUNT(
        DISTINCT CASE
          WHEN t.supply_transaction_number = 1 THEN t.supply_id
        END
      ) AS first_time_supply,
      COUNT(
        DISTINCT CASE
          WHEN t.demand_transaction_number = 1 THEN t.demand_id
        END
      ) AS first_time_demand,
      SUM(t.gross_amount_usd) AS total_gross_revenue_usd
    FROM
      warehouse.fact_transactions t
      JOIN geographies g ON t.geo_id = g.geo_id
    WHERE
      DATE(t.event_date) >= DATE_ADD('month', -6, DATE_TRUNC('month', CURRENT_DATE))
      AND DATE(t.event_date) < DATE_TRUNC('month', CURRENT_DATE)
      AND t.request_timestamp_utc >= DATE_ADD('month', -6, DATE_TRUNC('month', CURRENT_DATE))
      AND t.request_timestamp_utc < DATE_TRUNC('month', CURRENT_DATE)
      AND t.is_completed = TRUE
    GROUP BY
      1,
      2
  )
SELECT
  date_month,
  country_name,
  total_unique_supply,
  first_time_supply,
  total_unique_demand,
  first_time_demand,
  total_transactions,
  total_gross_revenue_usd
FROM
  monthly_metrics
ORDER BY
  date_month DESC,
  country_name ASC
