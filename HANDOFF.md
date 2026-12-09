# Handoff: CommiLink DS + AI final project (updated Wed Dec 9, 2026, 12:30 PM PH time)

> **Current scope and status**
> Use [Tab 8 of the implementation plan](https://docs.google.com/document/d/1Vv62cerOCJX86Qgg7pmEnsPl7Qw66f6jgoK8Jy4CMXs/edit?tab=t.a4o3oesr2hmx) and the [current setup guide](README.md). The instructions below record the earlier plan.
> The submission benchmark uses the [200 frozen requests](ai/experiments/results.md) from Yasmin’s commit. The two demo screens are Market Insights and Project Planner.
> The planner now handles exact budgets in centavos. Deadline Saver is retained as a Python experiment helper.

You are continuing work for Marc (4th-year BS CS). Read this whole file first.

## Project
- Combined final project for **Data Science** and **Artificial Intelligence** (same instructor). Group: Marc, Francine Alvarez, Yasmin Ilagan.
- Built on the 3rd years' app **CommiLink** (Flutter + Supabase freelance-commission marketplace with escrow): https://github.com/ZhaiSpace/CommiLink
- We work on branch **`ds-ai`** in their repo (Marc is a collaborator). **Never push to `main`, never open a PR.** Local clone: `~/Dev/CommiLink`.
- **DEADLINE: Fri Dec 11, 2026** (moved earlier). Everything, including both videos, must be done by then. Cut scope where needed.
- Plan doc: https://docs.google.com/document/d/1Vv62cerOCJX86Qgg7pmEnsPl7Qw66f6jgoK8Jy4CMXs/edit — tab 1 "marc's plan" has the full plan and the **Implementation tracker** table (task, owner, target, status, date done); its sub-tabs hold Francine's task reports; tab "transcripts" has the instructor requirements.

## Instructor requirements (Nov 18 meeting)
- **DS:** ASEAN Data Science Explorers (DSE) format; SDG-aligned data; EDA with Python/NumPy/pandas/Matplotlib; analytics inside the app UI; storytelling is the biggest share. DSE judging: Problem 10%, Analysis & Insights 25%, Relevancy & Impact 20%, Viability 15%, Innovation 15%, Presentation 15%.
- **AI:** existing classical algorithm (search/graph: BFS, A*...), not ML, nothing novel; research-based; scripts in GitHub; works on a real task inside the app with data.
- Separate DS and AI videos.

## What we build (one app, one repo)
1. **DS — SDG 8 story + in-app analytics.** Data: Fiverr Gigs (Hugging Face Ahad690, CC BY 4.0), Online Labour Index worker data (ILO + Oxford, CC BY), Upwork 2024 job posts (Kaggle asaniczka). App: Market Insights screen, price guide on Post a Service, trust score + "New" label on service cards.
2. **AI — A\* Project Planner.** Client picks ordered steps (e.g. Logo Design -> Social Media Design -> Website Development), budget, deadline; A* picks one listing + package tier per step = cheapest plan that fits, trusted sellers only. **Deadline Saver** reruns at deadline +3 and +7 days. Baselines: uniform-cost, greedy best-first, brute force.
3. FastAPI service bridges Python and Flutter.

## Status (Dec 9, 12:30 PM)
- Done (Marc, Dec 8): pipeline, A* planner + 5 passing tests, Deadline Saver, FastAPI service, raw data zipped on Drive, `ds/data/raw_checksums.txt` (SHA-256 per raw file; verify with `shasum -a 256 raw/fiverr/*.parquet raw/oli/*.txt raw/upwork/*.csv` from `ds/data`).
- Done (Francine, Dec 8): USD_TO_PHP = 64.1090 (BSP, 2026-12-04); reran notebook 01 (figures 01-04), regenerated insights.json/catalog.json; made OLI notebook `02_oli_eda.ipynb` (figures `05_oli_philippines_southeast_asia.png`, `06_oli_filipino_occupation_mix.png`).
- **Duplicate to resolve first:** two OLI notebooks exist.
  - Marc's `02_oli_philippines.ipynb` (figures `05_oli_asean_share.png`, `06_oli_ph_occupation_mix.png`): sums last 12 months (Sep 2023-Aug 2024), all 10 ASEAN countries. PH = 1.8% of world (9th of 201), 23.6% of ASEAN (2nd after Indonesia 48.2%); mix: creative 50.5%, software 25.5% (world 39.7%), clerical 13.7% (world 3.4%, ~4x).
  - Francine's `02_oli_eda.ipynb`: one date, compares only PH, Indonesia, Malaysia: creative 52.64%, software 23.72%, clerical 14.13%.
  - Recommended: keep Francine's notebook as the main file, add Marc's 12-month all-ASEAN section to it (a 12-month sum is steadier than one date and covers all ASEAN), delete the other notebook + its figures, and use one set of numbers everywhere (doc, deck, video). Agree with Francine before deleting her work.

## Repo layout (branch ds-ai)
```
ds/src/config.py      paths, USD_TO_PHP, CommiLink limits (PHP 50-50,000; 1-60 days), TRUST_PRIOR_WEIGHT=20,
                      MIN_LISTINGS_PER_SUBCATEGORY=30, PLANNER_MIN_REVIEWS=5, PLANNER_MIN_TRUST=4.5
ds/src/categories.py  Fiverr category -> CommiLink (Design, Programming, Video, Writing, else Other)
ds/src/pipeline.py    load_fiverr, clean (audit log), add_trust (Bayesian avg, is_new), share_within_limits,
                      build_insights, build_catalog, export -> ds/data/processed/{insights,catalog}.json
ds/notebooks/         01_fiverr_eda, 02_oli_eda (Francine), 02_oli_philippines (Marc), archive_upwork/
ds/data/raw/          NOT in git (gitignored; get the zip from the group Drive). fiverr/*.parquet, oli/*.txt, upwork/*.csv
ds/reports/figures/   chart PNGs
ai/planner/search.py  Option, Request(steps, budget, deadline, min_trust=4.5, min_reviews=5, objective="cheapest"),
                      astar/ucs/greedy/brute_force, plan(), deadline_saver(), load_catalog()
ai/tests/test_planner.py  5 tests
api/main.py           GET /health, /insights, /steps; POST /plan (plan + deadline_saver rows)
```

## Run (Mac, ~/Dev/CommiLink; Python 3.9 venv in .venv, keep code 3.9-compatible)
```
source .venv/bin/activate && pip install -r requirements-ds-ai.txt
cd ai && python -m pytest -q tests && cd ..
uvicorn api.main:app --host 0.0.0.0 --port 8000 --reload
curl -X POST localhost:8000/plan -H 'Content-Type: application/json' -d '{"steps":["Logo Design","Social Media Design","Website Development"],"budget":15000,"deadline":7}'
```

## Verified facts
- **Fiverr audit (headline DS finding):** 102,196 rows -> **1,325 unique listings** (98.7% exact copies from one contributor's 154 repeated uploads; dedup ignores scraped_at and tags). 3 unique PH sellers. 69 listings with 0 reviews ("New"), 1,116 with 5+.
- By category (unique): Programming 452, Other 380, Design 191, Writing 158, Video 144 (~29% outside CommiLink's 4).
- Planner uses 13 subcategories (inside the 4 categories, 30+ listings each). Catalog ~2,222 listing-tier options.
- Trust = (C*m + n*r)/(C+n), C=20, m = mean of rated listings. "Most trusted" objective rejected (+0.004 stars).
- First Deadline Saver test (200 random requests, old 58 PHP/USD rate): 196 feasible; later deadline cheaper in 9% (median saving PHP 2,610); 4 infeasible became feasible. Official numbers must come from the experiment script.
- A* expands few nodes on the real catalog (median ~3 vs UCS ~4) -> a scaling test on generated catalogs shows the difference.
- OLI caveats: weighted sample = shares only, no headcounts or growth; Upwork not covered (PH likely undercounted); platform coverage changed over the years.

## Next tasks (deadline Dec 11; owners in the doc tracker)
1. Resolve the duplicate OLI notebook (above).
2. **AI experiments** `ai/experiments/run_experiments.py`: ~200 generated requests from the real catalog (2-4 steps, budgets PHP 5k-40k, deadlines incl. tight 3-8 days), fixed seed; compare A*, UCS, greedy, brute force (brute force on a capped catalog ~10 listings x 3 tiers per step): optimal rate, cost gap, nodes expanded, runtime; Deadline Saver: % cheaper at +3/+7, median saving. Save CSV + figures to `ai/experiments/results/`. Optional if time: scaling test (nodes/runtime vs catalog size, A* vs UCS).
3. **Short research write-up** `ai/WRITEUP.md`: A* background (Hart, Nilsson & Raphael 1968; Russell & Norvig 2020), formulation (state, action, g, admissible + consistent h, goal, pruning, Pareto filter), results, limitations.
4. **App (Yasmin):** run the app (`flutter run`; Supabase URL + anon key are in `lib/config/supabase_config.dart`); add Market Insights screen (`/insights`, bundled insights.json fallback), price guide on Post a Service, trust score + New label on cards, Project Planner screen calling `/plan` with a small Deadline Saver chart. Prefer new files; don't break existing screens. Save a sample /plan response + screen recording as a demo backup.
5. **DS story (Francine):** Upwork EDA (client budgets by category vs Fiverr prices) if time; one chart + finding per DSE part (Problem: OLI; Catalog fit; Pricing; Speed; Trust; Recommendation); storyboard deck.
6. Record DS and AI videos; README + references; update the doc tracker.
7. Drop unless time: Where Do I Stand, SUS usability test.

## Rules
- Commit/push only when Marc asks, only to `ds-ai`. Never commit `.env`, Supabase service_role keys, or raw data. Pull before working (`git pull --ff-only origin ds-ai`).
- Run the tests after any planner change. State numbers with denominators and sources; never invent numbers.
- Marc prefers first-principles explanations with concrete examples, jargon defined, **no analogies** unless asked.
- After each completed task, update this file's Status section so the next agent can continue.
