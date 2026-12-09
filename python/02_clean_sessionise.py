"""
Step 2b - Clean the raw data, remove bots, build sessions, export clean CSVs
and write the data-quality report.
Run from the project root:  python python/02_clean_sessionise.py
Input : data/raw/raw_web_traffic.csv
Output: data/clean/hits_clean.csv, data/clean/sessions.csv, docs/data_quality_report.md
"""
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw" / "raw_web_traffic.csv"
CLEAN_DIR = ROOT / "data" / "clean"
REPORT = ROOT / "docs" / "data_quality_report.md"
CLEAN_DIR.mkdir(parents=True, exist_ok=True)
REPORT.parent.mkdir(parents=True, exist_ok=True)

SESSION_GAP = pd.Timedelta(minutes=30)
BOT_KEYWORDS = "bot|crawler|spider|python-requests|curl|wget|scrapy"
MAX_HITS_PER_MIN = 30      # a human cannot realistically exceed this

# ---------- 1. load ----------
df = pd.read_csv(RAW, dtype=str)
n_raw = len(df)

# ---------- 2. timestamps -> UTC (timezone fix) ----------
df["timestamp_utc"] = pd.to_datetime(df["timestamp"], utc=True, errors="coerce", format="ISO8601")

# ---------- 3. duplicates ----------
before = len(df)
df = df.drop_duplicates(subset=["user_id", "timestamp", "page_url", "event_type"])
n_dupes = before - len(df)

# ---------- 4. nulls ----------
before = len(df)
df = df.dropna(subset=["user_id", "timestamp_utc", "page_url"])
n_null_dropped = before - len(df)
n_source_filled = int(df["source"].isna().sum())
df["source"] = df["source"].fillna("unknown")

# ---------- 5. bots ----------
before = len(df)
ua_bot_users = set(df.loc[df["user_agent"].str.contains(BOT_KEYWORDS, case=False, na=False), "user_id"])
df["minute"] = df["timestamp_utc"].dt.floor("min")
per_min = df.groupby(["user_id", "minute"]).size()
fast_users = set(per_min[per_min >= MAX_HITS_PER_MIN].index.get_level_values(0))
bot_users = ua_bot_users | fast_users
df = df[~df["user_id"].isin(bot_users)].drop(columns="minute")
n_bot_rows = before - len(df)

# ---------- 6. sessionise (30-minute inactivity rule) ----------
df = df.sort_values(["user_id", "timestamp_utc"]).reset_index(drop=True)
gap = df.groupby("user_id")["timestamp_utc"].diff()
new_session = gap.isna() | (gap > SESSION_GAP)      # first hit of a user, or long gap
df["session_id"] = new_session.cumsum()

# ---------- 7. session table ----------
for ev in ["product_view", "add_to_cart", "checkout", "purchase"]:
    df[f"is_{ev}"] = df["event_type"] == ev

sessions = df.groupby("session_id").agg(
    user_id=("user_id", "first"),
    session_start=("timestamp_utc", "min"),
    session_end=("timestamp_utc", "max"),
    hits=("hit_id", "count"),
    source=("source", "first"),
    device=("device", "first"),
    country=("country", "first"),
    landing_page=("page_url", "first"),
    reached_product=("is_product_view", "max"),
    reached_cart=("is_add_to_cart", "max"),
    reached_checkout=("is_checkout", "max"),
    converted=("is_purchase", "max"),
).reset_index()

sessions["duration_sec"] = (sessions["session_end"] - sessions["session_start"]).dt.total_seconds().astype(int)
sessions["is_bounce"] = (sessions["hits"] == 1).astype(int)           # single-page session
sessions = sessions.sort_values(["user_id", "session_start"])
sessions["user_type"] = sessions.groupby("user_id").cumcount().map(lambda i: "new" if i == 0 else "returning")
sessions["session_date"] = sessions["session_start"].dt.strftime("%Y-%m-%d")
for c in ["reached_product", "reached_cart", "reached_checkout", "converted"]:
    sessions[c] = sessions[c].astype(int)
sessions = sessions.sort_values("session_id")

# ---------- 8. export ----------
TS = "%Y-%m-%d %H:%M:%S"
hits_out = df[["hit_id", "session_id", "user_id", "timestamp_utc", "page_url",
               "source", "device", "country", "event_type"]].copy()
hits_out["timestamp_utc"] = hits_out["timestamp_utc"].dt.strftime(TS)
sessions_out = sessions.copy()
sessions_out["session_start"] = sessions_out["session_start"].dt.strftime(TS)
sessions_out["session_end"] = sessions_out["session_end"].dt.strftime(TS)

hits_out.to_csv(CLEAN_DIR / "hits_clean.csv", index=False)
sessions_out.to_csv(CLEAN_DIR / "sessions.csv", index=False)

# ---------- 9. KPIs + data-quality report ----------
total = len(sessions)
bounce_rate = sessions["is_bounce"].mean() * 100
conv_rate = sessions["converted"].mean() * 100
avg_dur = sessions.loc[sessions["is_bounce"] == 0, "duration_sec"].mean()
f_land, f_prod = total, int(sessions["reached_product"].sum())
f_cart, f_chk, f_buy = (int(sessions[c].sum()) for c in ["reached_cart", "reached_checkout", "converted"])

report = f"""# Data Quality Report

| Step | Rows |
|------|------|
| Raw rows loaded | {n_raw:,} |
| Duplicate rows removed | {n_dupes:,} |
| Rows dropped (null user_id / timestamp / page_url) | {n_null_dropped:,} |
| Null `source` values filled with 'unknown' | {n_source_filled:,} |
| Bot users detected | {len(bot_users)} ({len(ua_bot_users)} by user-agent, {len(fast_users - ua_bot_users)} by hit rate >= {MAX_HITS_PER_MIN}/min) |
| Bot rows removed | {n_bot_rows:,} |
| **Clean rows** | **{len(df):,}** |

Timestamps in mixed local timezones were converted to UTC.
Sessions were built with a {SESSION_GAP.seconds // 60}-minute inactivity rule.

## Session KPIs (clean data)
- Total sessions: {total:,}
- Bounce rate: {bounce_rate:.1f}%
- Conversion rate: {conv_rate:.2f}%
- Avg session duration (non-bounce): {avg_dur:.0f} sec

## Funnel (sessions)
| Step | Sessions | % of landing |
|------|----------|--------------|
| Landing | {f_land:,} | 100% |
| Product view | {f_prod:,} | {f_prod / f_land * 100:.1f}% |
| Add to cart | {f_cart:,} | {f_cart / f_land * 100:.1f}% |
| Checkout | {f_chk:,} | {f_chk / f_land * 100:.1f}% |
| Purchase | {f_buy:,} | {f_buy / f_land * 100:.1f}% |
"""
REPORT.write_text(report, encoding="utf-8")
print(report)
print("Saved: data/clean/hits_clean.csv, data/clean/sessions.csv, docs/data_quality_report.md")
