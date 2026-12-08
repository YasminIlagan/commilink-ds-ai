"""Shared settings for the Data Science pipeline."""
from pathlib import Path

DS_ROOT = Path(__file__).resolve().parent.parent          # .../CommiLink/ds
RAW_FIVERR = DS_ROOT / "data" / "raw" / "fiverr"          # put the Hugging Face download here
RAW_OLI = DS_ROOT / "data" / "raw" / "oli"                # Online Labour Index files
RAW_UPWORK = DS_ROOT / "data" / "raw" / "upwork"          # optional dataset
PROCESSED = DS_ROOT / "data" / "processed"                # catalog.json, insights.json, cleaned tables
FIGURES = DS_ROOT / "reports" / "figures"

# USD -> PHP. PLACEHOLDER: replace with the BSP reference rate on the date you
# finalise the analysis, and write that date and source in the notebook and video.
USD_TO_PHP = 58.0
USD_TO_PHP_SOURCE = "PLACEHOLDER - set BSP reference rate and date"

# CommiLink's limits, from the 3rd years' supabase/schema_v2.sql
PRICE_MIN_PHP = 50
PRICE_MAX_PHP = 50_000
DELIVERY_MIN_DAYS = 1
DELIVERY_MAX_DAYS = 60
COMMILINK_CATEGORIES = ["Design", "Programming", "Video", "Writing"]

# Trust score (Bayesian average): weight C = how many "average" reviews every
# listing starts with. Tune it in the notebook and justify the value.
TRUST_PRIOR_WEIGHT = 20

# Group rules (Yasmin's proposal, adopted Dec 8)
MIN_LISTINGS_PER_SUBCATEGORY = 30   # a subcategory needs this many unique listings to be used
PLANNER_MIN_REVIEWS = 5             # planner skips sellers with fewer reviews
PLANNER_MIN_TRUST = 4.5             # planner skips sellers below this trust score
