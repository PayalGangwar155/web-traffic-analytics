-- =====================================================================
-- 01_ddl.sql  |  Website Traffic and User Behaviour Analysis
-- Star schema: 2 fact tables + 5 dimension tables + 2 staging tables
-- Run in Oracle SQL Developer with "Run Script" (F5)
-- =====================================================================

-- ---------- Drop old objects (safe to re-run) ----------
BEGIN
  FOR t IN (SELECT table_name FROM user_tables
            WHERE table_name IN ('FACT_PAGEVIEWS','FACT_SESSIONS','DIM_PAGE','DIM_DATE',
                                 'DIM_DEVICE','DIM_SOURCE','DIM_USER','STG_HITS','STG_SESSIONS'))
  LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS PURGE';
  END LOOP;
END;
/

-- ---------- Staging tables (raw CSV loaded here as text) ----------
CREATE TABLE stg_sessions (
  session_id       VARCHAR2(20),
  user_id          VARCHAR2(20),
  session_start    VARCHAR2(30),
  session_end      VARCHAR2(30),
  hits             VARCHAR2(10),
  source           VARCHAR2(30),
  device           VARCHAR2(20),
  country          VARCHAR2(5),
  landing_page     VARCHAR2(100),
  reached_product  VARCHAR2(2),
  reached_cart     VARCHAR2(2),
  reached_checkout VARCHAR2(2),
  converted        VARCHAR2(2),
  duration_sec     VARCHAR2(10),
  is_bounce        VARCHAR2(2),
  user_type        VARCHAR2(15),
  session_date     VARCHAR2(15)
);

CREATE TABLE stg_hits (
  hit_id        VARCHAR2(20),
  session_id    VARCHAR2(20),
  user_id       VARCHAR2(20),
  timestamp_utc VARCHAR2(30),
  page_url      VARCHAR2(100),
  source        VARCHAR2(30),
  device        VARCHAR2(20),
  country       VARCHAR2(5),
  event_type    VARCHAR2(30)
);

-- ---------- Dimension tables ----------
CREATE TABLE dim_user (
  user_key  NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id   VARCHAR2(20) NOT NULL UNIQUE,
  country   VARCHAR2(5)
);

CREATE TABLE dim_source (
  source_key   NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  source_name  VARCHAR2(30) NOT NULL UNIQUE
);

CREATE TABLE dim_device (
  device_key   NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  device_name  VARCHAR2(20) NOT NULL UNIQUE
);

CREATE TABLE dim_date (
  date_key    NUMBER(8) PRIMARY KEY,          -- YYYYMMDD
  full_date   DATE NOT NULL UNIQUE,
  day_name    VARCHAR2(10),
  day_of_week NUMBER(1),
  week_no     NUMBER(2),
  month_no    NUMBER(2),
  month_name  VARCHAR2(10),
  year_no     NUMBER(4)
);

CREATE TABLE dim_page (
  page_key       NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  page_url       VARCHAR2(100) NOT NULL UNIQUE,
  page_category  VARCHAR2(30)
);

-- ---------- Fact tables ----------
CREATE TABLE fact_sessions (
  session_id        NUMBER PRIMARY KEY,
  user_key          NUMBER NOT NULL REFERENCES dim_user(user_key),
  source_key        NUMBER NOT NULL REFERENCES dim_source(source_key),
  device_key        NUMBER NOT NULL REFERENCES dim_device(device_key),
  date_key          NUMBER(8) NOT NULL REFERENCES dim_date(date_key),
  session_start     TIMESTAMP NOT NULL,
  session_end       TIMESTAMP NOT NULL,
  landing_page      VARCHAR2(100),
  user_type         VARCHAR2(15),
  hits              NUMBER(6) NOT NULL,
  duration_sec      NUMBER(8) NOT NULL,
  is_bounce         NUMBER(1) NOT NULL CHECK (is_bounce IN (0,1)),
  reached_product   NUMBER(1) NOT NULL CHECK (reached_product IN (0,1)),
  reached_cart      NUMBER(1) NOT NULL CHECK (reached_cart IN (0,1)),
  reached_checkout  NUMBER(1) NOT NULL CHECK (reached_checkout IN (0,1)),
  converted         NUMBER(1) NOT NULL CHECK (converted IN (0,1))
);

CREATE TABLE fact_pageviews (
  hit_id      NUMBER PRIMARY KEY,
  session_id  NUMBER NOT NULL REFERENCES fact_sessions(session_id),
  page_key    NUMBER NOT NULL REFERENCES dim_page(page_key),
  date_key    NUMBER(8) NOT NULL REFERENCES dim_date(date_key),
  hit_time    TIMESTAMP NOT NULL,
  event_type  VARCHAR2(30) NOT NULL
);

-- ---------- Indexes on foreign keys (faster Power BI queries) ----------
CREATE INDEX ix_fs_user   ON fact_sessions(user_key);
CREATE INDEX ix_fs_source ON fact_sessions(source_key);
CREATE INDEX ix_fs_device ON fact_sessions(device_key);
CREATE INDEX ix_fs_date   ON fact_sessions(date_key);
CREATE INDEX ix_fp_sess   ON fact_pageviews(session_id);
CREATE INDEX ix_fp_page   ON fact_pageviews(page_key);

-- ---------- Check ----------
SELECT table_name FROM user_tables ORDER BY table_name;
