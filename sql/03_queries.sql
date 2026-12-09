-- =====================================================================
-- 03_queries.sql  |  Analytical SQL Queries for Web Traffic & Behavior
-- Uses exact columns from 01_ddl.sql star schema
-- =====================================================================

-- Q1. Executive KPI Summary
SELECT
  COUNT(*) AS total_sessions,
  COUNT(DISTINCT user_key) AS unique_users,
  SUM(hits) AS total_pageviews,
  ROUND(AVG(hits), 2) AS avg_pages_per_session,
  ROUND(AVG(duration_sec), 1) AS avg_session_duration_sec,
  ROUND(100 * AVG(is_bounce), 2) AS bounce_rate_pct,
  ROUND(100 * AVG(converted), 2) AS conversion_rate_pct
FROM fact_sessions;

-- Q2. Traffic Acquisition & Conversion Performance by Source (with Rank)
SELECT
  s.source_name,
  COUNT(*) AS sessions,
  ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS traffic_share_pct,
  ROUND(100 * AVG(f.is_bounce), 2) AS bounce_rate_pct,
  ROUND(AVG(f.duration_sec), 1) AS avg_duration_sec,
  SUM(f.converted) AS conversions,
  ROUND(100 * AVG(f.converted), 2) AS conversion_rate_pct,
  RANK() OVER (ORDER BY AVG(f.converted) DESC) AS cvr_rank
FROM fact_sessions f
JOIN dim_source s ON f.source_key = s.source_key
GROUP BY s.source_name
ORDER BY sessions DESC;

-- Q3. Device Performance Comparison (Mobile vs Desktop vs Tablet)
SELECT
  d.device_name,
  COUNT(*) AS sessions,
  ROUND(AVG(f.hits), 2) AS avg_hits,
  ROUND(AVG(f.duration_sec), 1) AS avg_duration_sec,
  ROUND(100 * AVG(f.is_bounce), 2) AS bounce_rate_pct,
  ROUND(100 * AVG(f.converted), 2) AS conversion_rate_pct
FROM fact_sessions f
JOIN dim_device d ON f.device_key = d.device_key
GROUP BY d.device_name
ORDER BY sessions DESC;

-- Q4. E-Commerce Conversion Funnel & Stage Drop-Off
WITH funnel AS (
  SELECT
    COUNT(*) AS stage_1_sessions,
    SUM(reached_product) AS stage_2_product,
    SUM(reached_cart) AS stage_3_cart,
    SUM(reached_checkout) AS stage_4_checkout,
    SUM(converted) AS stage_5_converted
  FROM fact_sessions
)
SELECT '1. All Sessions' AS funnel_stage, stage_1_sessions AS sessions, 100.00 AS pct_of_total FROM funnel UNION ALL
SELECT '2. Viewed Product', stage_2_product, ROUND(100 * stage_2_product / stage_1_sessions, 2) FROM funnel UNION ALL
SELECT '3. Added to Cart', stage_3_cart, ROUND(100 * stage_3_cart / stage_1_sessions, 2) FROM funnel UNION ALL
SELECT '4. Reached Checkout', stage_4_checkout, ROUND(100 * stage_4_checkout / stage_1_sessions, 2) FROM funnel UNION ALL
SELECT '5. Converted (Purchase)', stage_5_converted, ROUND(100 * stage_5_converted / stage_1_sessions, 2) FROM funnel;

-- Q5. New vs Returning User Behavior
SELECT
  user_type,
  COUNT(*) AS sessions,
  COUNT(DISTINCT user_key) AS users,
  ROUND(AVG(hits), 2) AS avg_hits,
  ROUND(AVG(duration_sec), 1) AS avg_duration_sec,
  ROUND(100 * AVG(is_bounce), 2) AS bounce_rate_pct,
  ROUND(100 * AVG(converted), 2) AS conversion_rate_pct
FROM fact_sessions
GROUP BY user_type
ORDER BY sessions DESC;

-- Q6. Daily Traffic Trend with 7-Day Rolling Average (Window Function)
WITH daily AS (
  SELECT
    dt.full_date,
    dt.day_name,
    COUNT(*) AS sessions,
    SUM(f.converted) AS conversions,
    ROUND(100 * AVG(f.converted), 2) AS cvr_pct
  FROM fact_sessions f
  JOIN dim_date dt ON f.date_key = dt.date_key
  GROUP BY dt.full_date, dt.day_name
)
SELECT
  full_date,
  day_name,
  sessions,
  ROUND(AVG(sessions) OVER (ORDER BY full_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS rolling_7d_sessions,
  conversions,
  cvr_pct
FROM daily
ORDER BY full_date;

-- Q7. Top Landing Pages by Volume & Bounce Rate
SELECT
  landing_page,
  COUNT(*) AS entries,
  ROUND(100 * AVG(is_bounce), 2) AS bounce_rate_pct,
  ROUND(AVG(duration_sec), 1) AS avg_duration_sec,
  ROUND(100 * AVG(converted), 2) AS conversion_rate_pct
FROM fact_sessions
GROUP BY landing_page
HAVING COUNT(*) >= 50
ORDER BY entries DESC;

-- Q8. Most Viewed Pages & Event Breakdown
SELECT
  p.page_category,
  p.page_url,
  COUNT(*) AS total_hits,
  COUNT(DISTINCT pv.session_id) AS unique_sessions,
  SUM(CASE WHEN pv.event_type = 'page_view' THEN 1 ELSE 0 END) AS page_views,
  SUM(CASE WHEN pv.event_type <> 'page_view' THEN 1 ELSE 0 END) AS micro_interactions
FROM fact_pageviews pv
JOIN dim_page p ON pv.page_key = p.page_key
GROUP BY p.page_category, p.page_url
ORDER BY total_hits DESC
FETCH FIRST 15 ROWS ONLY;