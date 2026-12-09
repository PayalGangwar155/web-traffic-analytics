Website Traffic and User Behaviour Analysis

End-to-end web analytics project: raw clickstream data is cleaned and sessionised in Python, modelled and queried in Oracle SQL, and presented in an interactive Power BI dashboard.

Problem Statement

The business needs to understand how visitors reach the website, how they browse, and where they drop off before converting. Raw analytics data contains bot traffic, duplicate hits, mixed timezones and single-page sessions that distort the numbers. This project produces verified KPIs and a dashboard for decision-making. Full details: docs/problem_statement.md

Tools Used
Python 3 (pandas, numpy)
Oracle SQL (Oracle XE / SQL Developer)
Power BI Desktop
Git and GitHub
Folder Structure
web-traffic-analysis/
|-- data/
|   |-- raw/            # generated raw data
|   |-- clean/          # cleaned and sessionised CSVs
|-- python/
|   |-- 01_generate_data.py
|   |-- 02_clean_sessionise.py
|-- sql/
|   |-- 01_ddl.sql      # table creation
|   |-- 02_load.sql     # data load
|   |-- 03_queries.sql  # analysis queries
|   |-- 04_views.sql    # views used by Power BI
|-- powerbi/            # .pbix dashboard file
|-- docs/
|   |-- problem_statement.md
|   |-- data_quality_report.md
|   |-- insights.md
|   |-- screenshots/
|-- README.md
How to Run
Install dependencies: pip install pandas numpy
Generate data: python python/01_generate_data.py
Clean and sessionise: python python/02_clean_sessionise.py
Create the database: run sql/01_ddl.sql in Oracle SQL Developer
Load data: run sql/02_load.sql (or use the SQL Developer import wizard on the CSVs in data/clean/)
Run queries and create views: run sql/03_queries.sql and sql/04_views.sql
Open the dashboard: open the .pbix file in powerbi/ and refresh the data source
Key Definitions
Term	Definition
Session	Hits from one user with no gap longer than 30 minutes
Bounce rate	Single-page sessions / total sessions
Conversion rate	Sessions with a purchase / total sessions
Funnel	Landing > Product View > Add to Cart > Checkout > Purchase
Data Cleaning Steps
Timestamps converted to UTC
Duplicates and null values removed
Bot traffic filtered out
Sessions built with a 30-minute inactivity rule
Single-page sessions flagged as bounces

Results are in docs/data_quality_report.md.

Dashboard

Features: KPI cards, conversion funnel, top pages, traffic sources, trend over time, slicers (date, device, country, source) and date drill-down.

Dashboard

Key Insights

See docs/insights.md. (Add your 3-5 main findings here once the dashboard is done.)

Verification

Session counts and bounce rates were checked manually on a sample day and matched across Python, SQL and Excel. Screenshots are in docs/screenshots/.

github link

Link: https://github.com/PayalGangwar155/web-traffic-analytics.git

Author

Payal Gangwar
