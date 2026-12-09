-- =====================================================================
-- 04_views.sql  |  Reporting Views for Power BI Dashboard
-- Uses exact columns from 01_ddl.sql star schema
-- =====================================================================

CREATE OR REPLACE VIEW vw_daily_kpi AS
SELECT
  dt.date_key,
  dt.full_date,
  dt.day_name,
  dt.day_of_week,
  dt.week_no,
  dt.month_no,
  dt.month_name,
  dt.year_no,
  src.source_name,
  dev.device_name,
  u.country,
  f.user_type,
  COUNT(*) AS sessions,
  COUNT(DISTINCT f.user_key) AS unique_users,
  SUM(f.hits) AS pageviews,
  SUM(f.duration_sec) AS total_duration_sec,
  SUM(f.is_bounce) AS bounce_sessions,
  SUM(f.reached_product) AS product_sessions,
  SUM(f.reached_cart) AS cart_sessions,
  SUM(f.reached_checkout) AS checkout_sessions,
  SUM(f.converted) AS conversions
FROM fact_sessions f
JOIN dim_date dt    ON f.date_key   = dt.date_key
JOIN dim_source src ON f.source_key = src.source_key
JOIN dim_device dev ON f.device_key = dev.device_key
JOIN dim_user u     ON f.user_key   = u.user_key
GROUP BY
  dt.date_key, dt.full_date, dt.day_name, dt.day_of_week,
  dt.week_no, dt.month_no, dt.month_name, dt.year_no,
  src.source_name, dev.device_name, u.country, f.user_type;

CREATE OR REPLACE VIEW vw_funnel_summary AS
SELECT
  src.source_name,
  dev.device_name,
  f.user_type,
  COUNT(*) AS stage_1_sessions,
  SUM(f.reached_product) AS stage_2_product,
  SUM(f.reached_cart) AS stage_3_cart,
  SUM(f.reached_checkout) AS stage_4_checkout,
  SUM(f.converted) AS stage_5_converted
FROM fact_sessions f
JOIN dim_source src ON f.source_key = src.source_key
JOIN dim_device dev ON f.device_key = dev.device_key
GROUP BY src.source_name, dev.device_name, f.user_type;

CREATE OR REPLACE VIEW vw_landing_page_perf AS
SELECT
  f.landing_page,
  dev.device_name,
  src.source_name,
  COUNT(*) AS entries,
  SUM(f.is_bounce) AS bounces,
  SUM(f.duration_sec) AS total_duration_sec,
  SUM(f.converted) AS conversions
FROM fact_sessions f
JOIN dim_device dev ON f.device_key = dev.device_key
JOIN dim_source src ON f.source_key = src.source_key
GROUP BY f.landing_page, dev.device_name, src.source_name;

CREATE OR REPLACE VIEW vw_page_performance AS
SELECT
  p.page_category,
  p.page_url,
  dt.full_date,
  COUNT(*) AS total_hits,
  COUNT(DISTINCT pv.session_id) AS unique_sessions,
  SUM(CASE WHEN pv.event_type = 'page_view' THEN 1 ELSE 0 END) AS page_views,
  SUM(CASE WHEN pv.event_type <> 'page_view' THEN 1 ELSE 0 END) AS interactions
FROM fact_pageviews pv
JOIN dim_page p  ON pv.page_key = p.page_key
JOIN dim_date dt ON pv.date_key = dt.date_key
GROUP BY p.page_category, p.page_url, dt.full_date;

-- Verify all 4 views created
SELECT view_name FROM user_views WHERE view_name LIKE 'VW_%' ORDER BY view_name;