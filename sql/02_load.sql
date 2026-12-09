-- =====================================================================
-- 02_load.sql  |  Populate Dimension & Fact Tables from Staging
-- Run in Oracle SQL Developer with "Run Script" (F5)
-- =====================================================================

-- ---------- Clean target tables (safe to re-run) ----------
DELETE FROM fact_pageviews;
DELETE FROM fact_sessions;
DELETE FROM dim_user;
DELETE FROM dim_source;
DELETE FROM dim_device;
DELETE FROM dim_page;
DELETE FROM dim_date;
COMMIT;

-- ---------- 1. Populate DIM_USER ----------
INSERT INTO dim_user (user_id, country)
SELECT user_id,
       MAX(country) AS country
FROM stg_sessions
GROUP BY user_id;

-- ---------- 2. Populate DIM_SOURCE ----------
INSERT INTO dim_source (source_name)
SELECT DISTINCT source
FROM stg_sessions;

-- ---------- 3. Populate DIM_DEVICE ----------
INSERT INTO dim_device (device_name)
SELECT DISTINCT device
FROM stg_sessions;

-- ---------- 4. Populate DIM_PAGE ----------
INSERT INTO dim_page (page_url, page_category)
SELECT DISTINCT page_url,
       CASE
         WHEN page_url IN ('/home', '/') THEN 'Landing'
         WHEN page_url LIKE '/product%'  THEN 'Product'
         WHEN page_url LIKE '/cart%'     THEN 'Cart'
         WHEN page_url LIKE '/checkout%' THEN 'Checkout'
         WHEN page_url LIKE '/order%' OR page_url LIKE '/purchase%' THEN 'Confirmation'
         WHEN page_url LIKE '/offer%'    THEN 'Offers'
         WHEN page_url LIKE '/blog%'     THEN 'Content'
         ELSE 'Other'
       END
FROM stg_hits;

-- ---------- 5. Populate DIM_DATE ----------
INSERT INTO dim_date (
  date_key, full_date, day_name, day_of_week, week_no, month_no, month_name, year_no
)
SELECT DISTINCT
       TO_NUMBER(TO_CHAR(d, 'YYYYMMDD')) AS date_key,
       d AS full_date,
       TRIM(TO_CHAR(d, 'Day', 'NLS_DATE_LANGUAGE=AMERICAN')) AS day_name,
       TO_NUMBER(TO_CHAR(d, 'D')) AS day_of_week,
       TO_NUMBER(TO_CHAR(d, 'IW')) AS week_no,
       TO_NUMBER(TO_CHAR(d, 'MM')) AS month_no,
       TRIM(TO_CHAR(d, 'Month', 'NLS_DATE_LANGUAGE=AMERICAN')) AS month_name,
       TO_NUMBER(TO_CHAR(d, 'YYYY')) AS year_no
FROM (
  SELECT DISTINCT TRUNC(TO_DATE(SUBSTR(session_start, 1, 10), 'YYYY-MM-DD')) AS d FROM stg_sessions
  UNION
  SELECT DISTINCT TRUNC(TO_DATE(SUBSTR(timestamp_utc, 1, 10), 'YYYY-MM-DD')) AS d FROM stg_hits
);

-- ---------- 6. Populate FACT_SESSIONS ----------
INSERT INTO fact_sessions (
  session_id, user_key, source_key, device_key, date_key,
  session_start, session_end, landing_page, user_type,
  hits, duration_sec, is_bounce, reached_product, reached_cart, reached_checkout, converted
)
SELECT TO_NUMBER(s.session_id),
       u.user_key,
       src.source_key,
       dev.device_key,
       TO_NUMBER(TO_CHAR(TO_DATE(SUBSTR(s.session_start, 1, 10), 'YYYY-MM-DD'), 'YYYYMMDD')),
       TO_TIMESTAMP(SUBSTR(REPLACE(s.session_start, 'T', ' '), 1, 19), 'YYYY-MM-DD HH24:MI:SS'),
       TO_TIMESTAMP(SUBSTR(REPLACE(s.session_end, 'T', ' '), 1, 19), 'YYYY-MM-DD HH24:MI:SS'),
       s.landing_page,
       s.user_type,
       TO_NUMBER(s.hits),
       ROUND(TO_NUMBER(s.duration_sec)),
       TO_NUMBER(s.is_bounce),
       TO_NUMBER(s.reached_product),
       TO_NUMBER(s.reached_cart),
       TO_NUMBER(s.reached_checkout),
       TO_NUMBER(s.converted)
FROM stg_sessions s
JOIN dim_user u     ON s.user_id = u.user_id
JOIN dim_source src ON s.source  = src.source_name
JOIN dim_device dev ON s.device  = dev.device_name;

-- ---------- 7. Populate FACT_PAGEVIEWS ----------
INSERT INTO fact_pageviews (
  hit_id, session_id, page_key, date_key, hit_time, event_type
)
SELECT TO_NUMBER(h.hit_id),
       TO_NUMBER(h.session_id),
       p.page_key,
       TO_NUMBER(TO_CHAR(TO_DATE(SUBSTR(h.timestamp_utc, 1, 10), 'YYYY-MM-DD'), 'YYYYMMDD')),
       TO_TIMESTAMP(SUBSTR(REPLACE(h.timestamp_utc, 'T', ' '), 1, 19), 'YYYY-MM-DD HH24:MI:SS'),
       h.event_type
FROM stg_hits h
JOIN dim_page p      ON h.page_url = p.page_url
JOIN fact_sessions f ON TO_NUMBER(h.session_id) = f.session_id;

COMMIT;

-- ---------- 8. Verify row counts across all tables ----------
SELECT 'DIM_USER' AS tbl, COUNT(*) AS cnt FROM dim_user UNION ALL
SELECT 'DIM_SOURCE', COUNT(*) FROM dim_source UNION ALL
SELECT 'DIM_DEVICE', COUNT(*) FROM dim_device UNION ALL
SELECT 'DIM_PAGE', COUNT(*) FROM dim_page UNION ALL
SELECT 'DIM_DATE', COUNT(*) FROM dim_date UNION ALL
SELECT 'FACT_SESSIONS', COUNT(*) FROM fact_sessions UNION ALL
SELECT 'FACT_PAGEVIEWS', COUNT(*) FROM fact_pageviews;