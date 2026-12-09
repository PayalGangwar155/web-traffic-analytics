# Website Traffic and User Behaviour Analysis

## 1. Problem Statement
The business needs to understand how visitors reach the website, how they move through it, and where they leave before converting. Raw web analytics data is noisy: it contains bot traffic, duplicate hits, mixed timezones and single-page sessions that distort the numbers. This project cleans the data in Python, models it in Oracle SQL, and presents verified KPIs in a Power BI dashboard so that decision-makers can see which sources, pages and funnel steps need attention.

## 2. Objectives
- Clean and standardise raw web analytics data (UTC timestamps, bots removed, duplicates removed).
- Build sessions from raw hits using a 30-minute inactivity rule.
- Store the data in a star schema in Oracle and expose KPIs through SQL views.
- Build an interactive Power BI dashboard with slicers and drill-down.
- Verify session counts manually and report data quality.

## 3. Key Definitions
| Term | Definition |
|------|------------|
| Hit | One recorded page view or event |
| Session | Hits from one user with no gap longer than 30 minutes |
| Bounce | A session containing only one page view |
| Bounce Rate | Bounced sessions / Total sessions |
| Conversion | A session that includes a purchase (or signup) event |
| Conversion Rate | Converting sessions / Total sessions |
| Avg Session Duration | Mean time between first and last hit in a session |
| New vs Returning | User's first-ever session vs later sessions |

## 4. Funnel Definition
Landing -> Product View -> Add to Cart -> Checkout -> Purchase
Drop-off % at each step = 1 - (sessions reaching step N+1 / sessions reaching step N)

## 5. KPIs
1. Total sessions
2. Bounce rate
3. Conversion rate
4. Average session duration
5. Top pages by views
6. Sessions by traffic source
7. Funnel drop-off per step

## 6. Data Challenges Handled
- Bot traffic (known bot user-agents, abnormal hit rates)
- Single-page sessions (counted as bounces, not removed)
- Timezone differences (all timestamps converted to UTC)
- Duplicates and null values

## 7. Tools
Python (pandas), Oracle SQL, Power BI, GitHub

## 8. Success Criteria
- Sessions, bounce rate and conversion funnel are correct and match a manual check on a sample.
- Top pages and traffic sources are shown clearly in the dashboard.

## 9. Deliverables
Problem statement and KPI definitions, ER/star schema diagram, Python cleaning script, Oracle SQL scripts (DDL, load, queries, views), Power BI .pbix with slicers and drill-down, data-quality report, insights summary, README, GitHub repository, demo video.
