# Data Science: Fair Pay, Trusted Teams

**What fair pay and trust look like for online freelancers, and what CommiLink should change**

Francine Alvarez, Yasmin Ilagan and Marc Santiago (4th year, BS Computer Science, BatStateU).
Analysis for CommiLink, the 3rd years' freelance commission app (Banaag, Bituin and Resaba),
in the ASEAN Data Science Explorers (DSE) format: problem, data, insights, recommendation,
impact.

---

## 1. Problem

**SDG 8: Decent work and economic growth.** Target 8.3 (support micro, small and medium
enterprises) and target 8.5 (decent work and equal pay for work of equal value).

Online freelancing is a source of work for many Filipinos. Much of it is arranged through
social media posts and chats, where clients risk paying for work they never receive,
freelancers risk not being paid, and neither side knows what a fair price is or whom to trust.

CommiLink already answers the payment risk with escrow. This analysis asks:

1. What kind of online freelance work do Filipinos do?
2. Do CommiLink's **4 categories**, **₱50 to ₱50,000 price limit** and **1 to 60 day delivery
   limit** fit real freelance listings?
3. What does a **typical price** look like per category, and can star ratings show **whom to trust**?

## 2. Data

| Dataset | What it holds | Why it fits CommiLink |
|---|---|---|
| **Online Labour Index (OLI)** worker data, ILO and Oxford Internet Institute | Weighted sample of active online freelancers by country and occupation, June 2017 to August 2024 (49,606 rows) | Who CommiLink's freelancers are: the Philippine occupation mix |
| **Fiverr Gigs** (Ahad690, Hugging Face, CC BY 4.0) | 102,196 rows, **1,325 records after deduplication**: category, price and delivery days for 3 package tiers, rating, review count | What sellers offer and charge, in the same shape as a CommiLink service listing |

Prices are converted at the BSP reference rate of **₱64.109 per USD** (2026-12-04).

**Limits we state up front**
* The Fiverr file has no stable listing ID. Removing rows that match on every field except
  the capture date and tags removed 98.7% of rows, leaving 1,325 records. These are
  deduplicated records, not independently verified unique listings. Only 3 come from
  Philippine sellers, so the Philippine picture comes from the OLI, not Fiverr.
* OLI numbers are **shares of a weighted sample**, not counts of workers, so they compare the
  mix of work between countries, not the number of workers. Only the Philippines, Indonesia
  and Malaysia have all six occupation rows on the latest common date (2024-08-01); this is
  not a full ASEAN comparison.
* Fiverr prices and delivery days are **advertised**, not what clients actually paid.

## 3. Method

Python (pandas, NumPy, Matplotlib) in `ds/notebooks/`:

1. **Audit and clean** (`ds/src/pipeline.py`): drop exact duplicates ignoring the capture date,
   parse prices and days, log how many rows each rule removes.
2. **Map categories**: Graphics & Design → Design, Programming & Tech → Programming,
   Video & Animation → Video, Writing & Translation → Writing; everything else → Other.
3. **Summarise** prices and delivery days by category and tier, and the share inside
   CommiLink's limits, with every denominator stated.
4. **Trust score**: Bayesian average rating, (C·m + n·r) / (C + n) with C = 20 and m = 4.90
   (mean rating of reviewed listings). Ratings with few reviews are pulled toward the mean;
   listings with no reviews are marked New.
5. **Export** `insights.json` (served to the app by our API) and `catalog.json` (used by the
   AI planner).

## 4. Insights

### Insight 1: Filipino freelancers do far more clerical and data entry work
*Charts: `reports/figures/05_oli_philippines_southeast_asia.png`,
`reports/figures/06_oli_filipino_occupation_mix.png` (notebook `02_oli_eda.ipynb`)*

Share of each country's weighted OLI sample, 1 August 2024:

| Occupation | Philippines | Indonesia | Malaysia |
|---|---|---|---|
| Creative and multimedia | 52.64% | 77.97% | 61.58% |
| Software development and technology | 23.72% | 16.68% | 29.47% |
| **Clerical and data entry** | **14.13%** | 3.13% | 2.42% |
| Sales and marketing support | 5.20% | 0.40% | 2.72% |
| Professional services | 2.71% | 0.59% | 0.41% |
| Writing and translation | 1.62% | 1.23% | 3.41% |

Clerical and data entry work (virtual assistance, data encoding) is about 1 in 7 Filipino
online freelancers in the sample, against about 1 in 30 in Indonesia and 1 in 40 in Malaysia.
**CommiLink has no category for it.**

### Insight 2: About 3 in 10 listings fall outside CommiLink's 4 categories
*Chart: `reports/figures/01_category_share.png`*

Of the 1,325 Fiverr records: Programming 34.1%, Design 14.4%, Writing 11.9%, Video 10.9%, and
**Other 28.7%**. The largest groups outside are **Data** (193 records) and
**Digital Marketing** (169).

### Insight 3: Basic prices fit the limit, but premium programming work does not
*Chart: `reports/figures/03_price_by_tier.png`*

| Category | Basic median | Standard median | Premium median | Premium inside ₱50,000 |
|---|---|---|---|---|
| Design | ₱2,244 | ₱6,090 | ₱9,777 | 80.6% (n = 180) |
| Programming | ₱6,411 | ₱28,849 | ₱63,788 | **40.5%** (n = 425) |
| Video | ₱3,366 | ₱12,501 | ₱19,233 | 83.3% (n = 144) |
| Writing | ₱4,488 | ₱7,693 | ₱10,899 | 89.7% (n = 155) |

93.6% to 99.4% of basic packages fit the ₱50 to ₱50,000 limit. For premium Programming
packages, **fewer than half do**: the ₱50,000 cap blocks most large software jobs.

### Insight 4: Star ratings cannot separate sellers
*Chart: `reports/figures/02_rating_vs_trust.png`*

The median rating is **4.9 stars** and the median review count is 45, so almost every seller
looks the same by stars alone: a 5.0 from 1 review looks better than a 4.9 from hundreds.
The trust score weighs ratings by their number of reviews. 69 records (5.2%) have no reviews
and would show no meaningful rating.

### Insight 5: The 60-day delivery limit fits
*Chart: `reports/figures/04_delivery_days.png`*

Median delivery is 3, 5 and 7 days for basic, standard and premium packages. All basic and
standard packages fit within 60 days, and 99.1% or more of premium packages do.

## 5. Recommendations for CommiLink

| # | Recommendation | Based on |
|---|---|---|
| 1 | **Add categories** for *Admin & Data Entry* (virtual assistance) and *Data & Marketing*. Also align the Post a Service form with the database: the form lists 12 categories, but `supabase/schema.sql` accepts only the 4 | Insights 1 and 2 |
| 2 | **Set the price cap per category**, or raise it for Programming | Insight 3 |
| 3 | **Show typical price ranges per category** so freelancers and clients can judge a fair price | Insight 3 |
| 4 | **Show the number of reviews next to the star rating**, or a review-weighted score | Insight 4 |
| 5 | **Keep the 60-day delivery limit** | Insight 5 |

## 6. Impact and what we added to the app

Recommendation 3 is demonstrated in our version of CommiLink (`ds-ai` branch): the
**Market Insights** screen (side menu) shows price ranges and delivery days per category and
package tier, and each category's share of listings.

Its numbers come from `insights.json`, produced by this pipeline and served by our reusable
API (`GET /insights` in `api/main.py`), with a copy bundled in the app as a fallback. Any other
app can call the same endpoint.

This supports SDG target 8.5: freelancers see what work like theirs is typically priced at
before they set a price, and the app can serve the kinds of work Filipino freelancers do.

## 7. Limitations

* Fiverr: a scraped sample, deduplicated without a source listing ID, with advertised rather
  than paid prices.
* OLI: weighted sample shares, not worker counts; three countries with complete occupation
  profiles, not all of ASEAN; it does not cover Upwork.
* The trust score smooths star ratings; it does not measure actual on-time delivery.
* Client-side budgets (Upwork job posts) are not included yet; the group will decide whether
  that comparison is relevant enough to add.

## 8. Reproduce

```bash
pip install -r requirements-ds-ai.txt
# put the raw files in ds/data/raw/{fiverr,oli}/ (checksums in ds/data/raw_checksums.txt)
jupyter lab   # run ds/notebooks/01_fiverr_eda.ipynb and 02_oli_eda.ipynb top to bottom
```

## 9. References

Ahad690. *Fiverr Gigs* [Dataset]. Hugging Face, CC BY 4.0.
https://huggingface.co/datasets/Ahad690/fiverr-gigs

Bangko Sentral ng Pilipinas. Reference exchange rate bulletin, 4 December 2026.
https://www.bsp.gov.ph/statistics/external/exchrates.aspx

Kässi, O., and Lehdonvirta, V. (2018). Online Labour Index: Measuring the online gig economy
for policy and research. *Technological Forecasting and Social Change, 137*, 241–248.

Kässi, O., Stephany, F., and Lehdonvirta, V. Online Labour Index worker data
[Dataset]. Figshare. https://doi.org/10.6084/m9.figshare.3761562

Online Labour Observatory (ILO and Oxford Internet Institute).
https://onlinelabourobservatory.org/

Stephany, F., Kässi, O., Rani, U., and Lehdonvirta, V. (2021). Online Labour Index 2020:
New ways to measure the world's remote freelancing market. *Big Data & Society, 8*.
https://arxiv.org/abs/2105.09148

United Nations. Sustainable Development Goal 8: Decent work and economic growth.
https://sdgs.un.org/goals/goal8
