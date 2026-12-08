# CommiLink: Data Science + AI layer (4th-year final project)

Francine Alvarez, Yasmin Ilagan, Marc Santiago. Built on the 3rd years' CommiLink app.
Plan: https://docs.google.com/document/d/1Vv62cerOCJX86Qgg7pmEnsPl7Qw66f6jgoK8Jy4CMXs/edit

## Layout (one repo, our branch `ds-ai`)
```
lib/, android/, supabase/   the 3rd years' Flutter app (our new screens go in lib/ too)
ds/                         Data Science: data, pipeline, EDA notebook, charts
  data/raw/fiverr/          Fiverr Gigs download (not in git)
  data/raw/oli/             Online Labour Index files (not in git)
  data/raw/upwork/          optional Upwork data (not in git)
  data/processed/           catalog.json, insights.json (made by the notebook)
  notebooks/01_fiverr_eda.ipynb
  src/                      config, category mapping, pipeline functions
  reports/figures/          charts for the storyboard and video
ai/                         AI: A* planner + baselines (UCS, greedy, brute force), tests
api/                        FastAPI service the app calls: /insights, /steps, /plan
requirements-ds-ai.txt      Python packages
```

## Setup (Mac, once)
```bash
cd ~/Dev/CommiLink
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements-ds-ai.txt
```

## Get the data
1. Fiverr Gigs: open https://huggingface.co/datasets/Ahad690/fiverr-gigs, **Files and versions** tab,
   download the data file(s) (.parquet or .csv) into `ds/data/raw/fiverr/`.
2. Online Labour Index: https://onlinelabourobservatory.org/ → download the worker data into `ds/data/raw/oli/`.

## Run order
```bash
source .venv/bin/activate
jupyter lab                       # run ds/notebooks/01_fiverr_eda.ipynb top to bottom
pytest ai/tests -q                # A* must match brute force
uvicorn api.main:app --host 0.0.0.0 --port 8000 --reload
# check: http://localhost:8000/docs  (try /insights and /plan there)
```
The phone reaches the service at `http://<your-laptop-IP>:8000` on the same Wi-Fi.

## Before you edit
- USD to PHP uses the BSP reference rate of PHP 64.1090 per USD dated 2026-12-04
  (`https://www.bsp.gov.ph/statistics/external/exchrates.aspx`). Rerun the EDA to refresh
  PHP outputs whenever the configured rate changes.
- `TRUST_PRIOR_WEIGHT` (C in the trust score) needs a value we can justify in the video.

## Git
This folder is a clone of ZhaiSpace/CommiLink on branch `ds-ai`. After forking on GitHub:
```bash
git remote rename origin upstream
git remote add origin https://github.com/<your-username>/CommiLink.git
git push -u origin ds-ai
```
`git pull upstream main` brings in the 3rd years' later changes.
