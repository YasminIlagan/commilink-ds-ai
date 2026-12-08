"""Load, clean and summarise the Fiverr Gigs data, then export files for the app.

Every cleaning step records how many rows it removed (Francine's audit rule),
so the notebook can print an exclusion table with stated denominators.
"""
from __future__ import annotations
import json
from datetime import date
import numpy as np
import pandas as pd

from . import config
from .categories import to_commilink

TIERS = ["basic", "standard", "premium"]
NUMERIC = ["rating", "review_count"] + [f"{t}_price" for t in TIERS] + [f"{t}_delivery_days" for t in TIERS]


def load_fiverr(raw_dir=config.RAW_FIVERR) -> pd.DataFrame:
    """Read every .parquet / .csv / .jsonl file in raw_dir into one table."""
    files = sorted(list(raw_dir.glob("*.parquet")) + list(raw_dir.glob("*.csv")) + list(raw_dir.glob("*.jsonl")))
    if not files:
        raise FileNotFoundError(f"No Fiverr files in {raw_dir}. Download them from "
                                "https://huggingface.co/datasets/Ahad690/fiverr-gigs (Files tab).")
    frames = []
    for f in files:
        if f.suffix == ".parquet":
            frames.append(pd.read_parquet(f))
        elif f.suffix == ".csv":
            frames.append(pd.read_csv(f))
        else:
            frames.append(pd.read_json(f, lines=True))
    return pd.concat(frames, ignore_index=True)


def clean(df: pd.DataFrame) -> tuple[pd.DataFrame, pd.DataFrame]:
    """Return (clean table, audit log). The audit log lists rows removed per rule."""
    log = []
    def step(name, before, after):
        log.append({"rule": name, "rows_before": before, "removed": before - after, "rows_after": after})

    df = df.copy()
    for col in ["category", "subcategory", "title", "seller_level", "seller_country", "currency"]:
        if col in df:
            df[col] = df[col].astype("string").str.strip()
    for col in NUMERIC:
        if col in df:
            df[col] = pd.to_numeric(df[col], errors="coerce")

    # A listing repeated in the raw files is the same listing even if its capture
    # date differs, so scraped_at is ignored. tags (a list) is ignored too.
    n = len(df)
    df = df.drop_duplicates(subset=[c for c in df.columns if c not in ("tags", "scraped_at")])
    step("duplicate listings (ignoring capture date)", n, len(df))

    n = len(df)
    df = df[df["currency"].fillna("USD") == "USD"]
    step("non-USD prices", n, len(df))

    n = len(df)
    df = df[df["basic_price"].notna() & (df["basic_price"] > 0)
            & df["basic_delivery_days"].notna() & (df["basic_delivery_days"] > 0)]
    step("missing or invalid basic price / delivery days", n, len(df))

    df["commilink_category"] = df["category"].map(to_commilink)
    for t in TIERS:
        df[f"{t}_price_php"] = df[f"{t}_price"] * config.USD_TO_PHP
    df = df.reset_index(drop=True)
    return df, pd.DataFrame(log)


def add_trust(df: pd.DataFrame, C: float = config.TRUST_PRIOR_WEIGHT) -> pd.DataFrame:
    """Bayesian average rating: (C*m + n*r) / (C + n).
    m is the mean rating over listings that have reviews only. Listings with no
    reviews get trust = m but are flagged is_new, and the app shows them as "New"."""
    df = df.copy()
    n = df["review_count"].fillna(0).clip(lower=0)
    r = df["rating"].fillna(0)
    m = df.loc[n > 0, "rating"].mean()
    df["trust"] = (C * m + n * r) / (C + n)
    df["is_new"] = n == 0
    return df


def share_within_limits(df: pd.DataFrame, tier: str = "basic") -> pd.DataFrame:
    """Per category: listings with that tier, and the share inside CommiLink's price and delivery limits."""
    price, days = df[f"{tier}_price_php"], df[f"{tier}_delivery_days"]
    has = price.notna() & days.notna()
    sub = df[has].assign(
        price_ok=price[has].between(config.PRICE_MIN_PHP, config.PRICE_MAX_PHP),
        days_ok=days[has].between(config.DELIVERY_MIN_DAYS, config.DELIVERY_MAX_DAYS),
    )
    sub["both_ok"] = sub["price_ok"] & sub["days_ok"]
    out = sub.groupby("commilink_category")[["price_ok", "days_ok", "both_ok"]].mean().mul(100).round(1)
    out.insert(0, "listings (denominator)", sub.groupby("commilink_category").size())
    return out


def build_insights(df: pd.DataFrame) -> dict:
    """Numbers behind the app's Market Insights screen and price guide."""
    cats = {}
    for cat, g in df.groupby("commilink_category"):
        tiers = {}
        for t in TIERS:
            p = g[f"{t}_price_php"].dropna(); d = g[f"{t}_delivery_days"].dropna()
            if len(p) == 0:
                continue
            tiers[t] = {
                "n": int(len(p)),
                "price_php": {q: round(float(p.quantile(v)), 0) for q, v in [("p25", .25), ("median", .5), ("p75", .75)]},
                "delivery_days_median": float(d.median()) if len(d) else None,
            }
        rated = g[~g["is_new"]]
        cats[cat] = {"share_of_listings": round(len(g) / len(df), 4), "listings": int(len(g)), "tiers": tiers,
                     "median_trust": round(float(rated["trust"].median()), 2) if len(rated) else None,
                     "new_listings": int(g["is_new"].sum())}
    return {"generated": date.today().isoformat(), "usd_to_php": config.USD_TO_PHP,
            "usd_to_php_source": config.USD_TO_PHP_SOURCE, "total_listings": int(len(df)), "categories": cats}


def build_catalog(df: pd.DataFrame, per_subcategory: int = 200, seed: int = 42) -> list[dict]:
    """Planner catalog: one option per listing and package tier, CommiLink categories only,
    and only subcategories with at least MIN_LISTINGS_PER_SUBCATEGORY unique listings.
    Samples up to `per_subcategory` listings per subcategory so the app stays light.
    Review and trust filters are applied by the planner, so they can be changed per request."""
    keep = df[df["commilink_category"] != "Other"]
    counts = keep["subcategory"].value_counts()
    keep = keep[keep["subcategory"].isin(counts[counts >= config.MIN_LISTINGS_PER_SUBCATEGORY].index)]
    keep = keep.sample(frac=1, random_state=seed).groupby("subcategory").head(per_subcategory)
    out = []
    for i, row in keep.reset_index(drop=True).iterrows():
        for t in TIERS:
            price, days = row[f"{t}_price_php"], row[f"{t}_delivery_days"]
            if pd.isna(price) or pd.isna(days):
                continue
            out.append({"listing": int(i), "title": str(row["title"])[:120], "category": row["commilink_category"],
                        "step": str(row["subcategory"]), "tier": t, "price": round(float(price), 2),
                        "days": int(days), "trust": round(float(row["trust"]), 3),
                        "review_count": int(row["review_count"]) if pd.notna(row["review_count"]) else 0})
    return out


def export(insights: dict, catalog: list[dict], out_dir=config.PROCESSED) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / "insights.json").write_text(json.dumps(insights, indent=1))
    (out_dir / "catalog.json").write_text(json.dumps(catalog))
