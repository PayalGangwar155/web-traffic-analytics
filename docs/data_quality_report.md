# Data Quality Report

## 1. Clickstream Cleaning & Row Audit (`02_clean_sessionise.py`)

| Step | Rows |
| :--- | :--- |
| Raw rows loaded | 57,043 |
| Duplicate rows removed | 606 |
| Rows dropped (null `user_id` / `timestamp` / `page_url`) | 449 |
| Null `source` values filled with `'unknown'` | 557 |
| Bot users detected | 30 (25 by user-agent, 5 by hit rate >= 30/min) |
| Bot rows removed | 15,014 |
| **Clean rows** | **40,974** |

### Standardization & Sessionisation Rules
* **Timezone Normalization:** Timestamps in mixed local timezones were converted to **UTC** and mapped to `DIM_DATE` (`DATE_KEY`).
* **30-Minute Inactivity Rule:** Sequential user hits were grouped into distinct sessions whenever inactivity exceeded **30 minutes**, producing **14,999 verified sessions**.
* **Single-Page Bounce Flagging:** Sessions with a single pageview (`PAGEVIEWS = 1`) were flagged as bounces (**5,678 bounce sessions**).

---

## 2. Session KPIs (Clean Data vs. Power BI)

| Metric | Python / SQL Value | Power BI Visual | Status |
| :--- | :--- | :--- | :--- |
| **Total Sessions** | 14,999 | 15.00K (14,999) | Matched |
| **Total Clean Pageviews** | 40,974 | 40.97K | Matched |
| **Bounce Rate** | 37.86% (37.9%) | 0.38 (37.86%) | Matched |
| **Conversion Rate** | 10.41% (1,562 orders) | 0.10 (10.41%) | Matched |
| **Avg Session Duration (Non-Bounce)** | 261 sec | — | Verified |
| **Avg Session Duration (All Sessions)** | 162.28 sec | 162.28 | Matched |

---

## 3. Funnel Reconciliation (`VW_FUNNEL_SUMMARY`)

| Step | Sessions | % of Landing | Drop-Off from Previous Step |
| :--- | :--- | :--- | :--- |
| **Landing** | 14,999 | 100.0% | — |
| **Product View** | 9,268 | 61.8% | -38.2% |
| **Add to Cart** | 3,687 | 24.6% | -60.2% |
| **Checkout** | 2,228 | 14.9% | -39.6% |
| **Purchase** | 1,562 | 10.4% | -29.9% |

---

## 4. Schema & Referential Integrity Checks
* **Zero Orphaned Facts:** 100% of records in `FACT_SESSIONS` and `FACT_PAGEVIEWS` joined cleanly to `DIM_DATE`, `DIM_SOURCE`, `DIM_DEVICE`, `DIM_PAGE`, and `DIM_USER`.
* **Monotonic Funnel Integrity:** Verified strict stage progression (`14,999 >= 9,268 >= 3,687 >= 2,228 >= 1,562`) with zero orphaned checkout or purchase events.