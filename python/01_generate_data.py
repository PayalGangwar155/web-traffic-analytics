"""
Step 2a - Generate a synthetic raw web-analytics dataset.
Deliberately injects: bots, mixed timezones, duplicates, nulls, single-page sessions.
Run from the project root:  python python/01_generate_data.py
Output: data/raw/raw_web_traffic.csv
"""
from datetime import datetime, timedelta, timezone
from pathlib import Path

import numpy as np
import pandas as pd

rng = np.random.default_rng(42)
ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "data" / "raw"
OUT_DIR.mkdir(parents=True, exist_ok=True)

N_USERS = 6000
START = datetime(2026, 10, 1, tzinfo=timezone.utc)
DAYS = 30

SOURCES = ["organic", "direct", "social", "email", "paid", "referral"]
SOURCE_P = [0.35, 0.25, 0.15, 0.08, 0.12, 0.05]
BOUNCE_P = {"organic": 0.40, "direct": 0.25, "social": 0.60,
            "email": 0.20, "paid": 0.50, "referral": 0.35}
DEVICES = ["mobile", "desktop", "tablet"]
DEVICE_P = [0.58, 0.37, 0.05]
COUNTRY_OFFSET_H = {"IN": 5.5, "US": -5, "GB": 0, "DE": 1, "AU": 10}
COUNTRIES = list(COUNTRY_OFFSET_H)
COUNTRY_P = [0.45, 0.20, 0.12, 0.10, 0.13]

LANDING = ["/home", "/products", "/blog", "/offers"]
BROWSE = ["/products", "/blog", "/about", "/offers"]
PRODUCTS = [f"/product/{i}" for i in range(1, 21)]

HUMAN_UA = [
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/118.0",
    "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0) Safari/604.1",
    "Mozilla/5.0 (Linux; Android 13) Chrome/118.0 Mobile",
    "Mozilla/5.0 (Macintosh; Intel Mac OS X 13_5) Safari/605.1",
]
BOT_UA = [
    "Googlebot/2.1 (+http://www.google.com/bot.html)",
    "Mozilla/5.0 (compatible; Bingbot/2.0)",
    "AhrefsBot/7.0",
    "python-requests/2.31.0",
    "Mozilla/5.0 (compatible; SemrushBot/7)",
]


def fmt_local(utc_dt, country):
    """Return an ISO timestamp in the user's local time WITH its offset (mixed timezones)."""
    off = COUNTRY_OFFSET_H[country]
    local = utc_dt + timedelta(hours=off)
    sign = "+" if off >= 0 else "-"
    hh, mm = int(abs(off)), int(round((abs(off) % 1) * 60))
    return local.strftime("%Y-%m-%dT%H:%M:%S") + f"{sign}{hh:02d}:{mm:02d}"


rows = []


def add_hit(user_id, utc_dt, country, page, source, device, event, ua):
    rows.append({
        "user_id": user_id,
        "timestamp": fmt_local(utc_dt, country),
        "page_url": page,
        "source": source,
        "device": device,
        "country": country,
        "event_type": event,
        "user_agent": ua,
    })


# ---------- human users ----------
for u in range(1, N_USERS + 1):
    user_id = f"U{u:05d}"
    country = rng.choice(COUNTRIES, p=COUNTRY_P)
    device = rng.choice(DEVICES, p=DEVICE_P)
    ua = rng.choice(HUMAN_UA)
    n_sessions = min(1 + rng.poisson(1.5), 8)

    for _ in range(n_sessions):
        source = rng.choice(SOURCES, p=SOURCE_P)
        t = START + timedelta(days=int(rng.integers(0, DAYS)),
                              seconds=int(rng.integers(0, 86400)))

        # build the page sequence for this session
        if rng.random() < BOUNCE_P[source]:
            seq = [(rng.choice(LANDING), "pageview")]            # bounce: 1 hit
        else:
            seq = [(rng.choice(LANDING), "pageview")]
            for _b in range(int(rng.integers(0, 3))):
                seq.append((rng.choice(BROWSE), "pageview"))
            seq.append((rng.choice(PRODUCTS), "product_view"))   # always >= 2 hits
            if rng.random() < 0.40:
                seq.append(("/cart", "add_to_cart"))
                if rng.random() < 0.60:
                    seq.append(("/checkout", "checkout"))
                    if rng.random() < 0.70:
                        seq.append(("/thank-you", "purchase"))

        for page, event in seq:
            add_hit(user_id, t, country, page, source, device, event, ua)
            t += timedelta(seconds=int(rng.integers(5, 180)))

# ---------- bots ----------
# 25 declared bots (bot user-agent, rapid hits)
for b in range(25):
    uid = f"BOT{b:03d}"
    country = rng.choice(COUNTRIES)
    t = START + timedelta(days=int(rng.integers(0, DAYS)), seconds=int(rng.integers(0, 86400)))
    ua = rng.choice(BOT_UA)
    for _ in range(int(rng.integers(300, 800))):
        add_hit(uid, t, country, rng.choice(LANDING + BROWSE + PRODUCTS),
                "direct", "desktop", "pageview", ua)
        t += timedelta(seconds=int(rng.integers(1, 3)))

# 5 stealth bots (look like a normal browser, but 100+ hits per minute)
for b in range(5):
    uid = f"SBOT{b:03d}"
    country = rng.choice(COUNTRIES)
    t = START + timedelta(days=int(rng.integers(0, DAYS)), seconds=int(rng.integers(0, 86400)))
    for _ in range(int(rng.integers(300, 600))):
        add_hit(uid, t, country, rng.choice(PRODUCTS), "organic", "desktop",
                "pageview", HUMAN_UA[0])
        t += timedelta(milliseconds=int(rng.integers(300, 900)))

df = pd.DataFrame(rows)

# ---------- inject dirt: nulls + duplicates ----------
n = len(df)
df.loc[rng.choice(n, int(n * 0.005), replace=False), "page_url"] = None
df.loc[rng.choice(n, int(n * 0.003), replace=False), "user_id"] = None
df.loc[rng.choice(n, int(n * 0.010), replace=False), "source"] = None
dupes = df.sample(int(n * 0.01), random_state=1)
df = pd.concat([df, dupes], ignore_index=True)

# shuffle (raw logs are not neatly sorted) and add hit_id
df = df.sample(frac=1, random_state=7).reset_index(drop=True)
df.insert(0, "hit_id", range(1, len(df) + 1))

out = OUT_DIR / "raw_web_traffic.csv"
df.to_csv(out, index=False)
print(f"Generated {len(df):,} raw rows -> {out}")
