# Data Science: Fair Pay, Trusted Teams

**What fair pay and trust look like for online freelancers, and what CommiLink should change**

Francine Alvarez, Yasmin Ilagan and Marc Santiago (4th year, BS Computer Science, BatStateU).
Analysis for CommiLink, the 3rd years' freelance commission app (Banaag, Bituin and Resaba),
in the ASEAN Data Science Explorers (DSE) format: problem, data, insights, recommendation,
impact.

---

## 1. Problem

**SDG 8: Decent work and economic growth.** Target 8.3 (support micro, small and medium
enterprises) and target 8.5 (decent work and equal pay for work of equal value) [UN1].

Online freelancing is a source of work for many Filipinos. Much of it is arranged through
social media posts and chats, where clients risk paying for work they never receive,
freelancers risk not being paid, and neither side knows what a fair price is or whom to trust.
This is project motivation, not a finding measured by the datasets below. **MANUAL
CONFIRMATION REQUIRED:** add an empirical source for the scale of Filipino online freelancing,
social-media arrangements, and associated payment risks.

Whether CommiLink's escrow addresses payment risk requires an internal project source
(**MANUAL CONFIRMATION REQUIRED**). This analysis asks:

1. What kind of online freelance work do Filipinos do?
2. Do CommiLink's **4 categories**, **₱50 to ₱50,000 price limit** and **1 to 60 day delivery
   limit** [PROJECT1] fit real freelance listings?
3. What does a **typical price** look like per category, and can star ratings show **whom to trust**?

## 2. Data

| Dataset | What it holds | Why it fits CommiLink |
|---|---|---|
| **Online Labour Index (OLI)** worker data, ILO and Oxford Internet Institute [OLI1, OLI2, OLI3, OLI4, OLI5] | Weighted sample of recently active platform profiles by country and occupation, June 2017 to August 2024 (49,606 rows) | Describes the occupation mix in this weighted sample, not the national freelancer workforce |
| **Fiverr Gigs** (Ahad690, Hugging Face, CC BY 4.0) [F1] | 102,196 rows, **1,325 records after deduplication**: category, price and delivery days for 3 package tiers, rating, review count | What sellers offer and charge, in the same shape as a CommiLink service listing |

Prices are converted at the BSP Daily Philippine Peso per US Dollar Rate of **₱64.1090 per USD**
(2026-12-04) [FX1].

**Limits we state up front**
* The Fiverr file has no stable listing ID. Removing rows that match on every field except
  the capture date and tags removed 98.7% of rows, leaving 1,325 records [F1]. These are
  deduplicated records, not independently verified unique listings. Only 3 come from
  Philippine sellers, so the Philippine picture comes from the OLI, not Fiverr.
* OLI numbers are **shares of a weighted sample**, not counts of workers, so they compare the
  mix of work between countries, not the number of workers. Only the Philippines, Indonesia
  and Malaysia have all six occupation rows on the latest common date (2024-08-01) [OLI1,
  OLI2]; this is not a full ASEAN comparison.
* Fiverr prices and delivery days are **advertised**, not what clients actually paid.

The OLI sample definition and relative-share interpretation follow the supplied codebook and
its linked methodology [OLI2], with further OLI context in [OLI3, OLI4, OLI5].

## 3. Method

Python (pandas, NumPy, Matplotlib) in `ds/notebooks/`:

1. **Audit and clean** (`ds/src/pipeline.py`): drop exact duplicates while ignoring both
   `scraped_at` and `tags`, parse prices and days, and log how many rows each rule removes.
2. **Map categories**: Graphics & Design → Design, Programming & Tech → Programming,
   Video & Animation → Video, Writing & Translation → Writing; everything else → Other.
3. **Summarise** prices and delivery days by category and tier, and the share inside
   CommiLink's limits, with every denominator stated.
4. **Trust score**: Bayesian average rating, (C·m + n·r) / (C + n) with C = 20 and
   m = 4.9033 (mean rating of reviewed listings, shown as 4.90 to two decimals). Ratings
   with few reviews are pulled toward the mean;
   listings with no reviews are marked New.
5. **Export** `insights.json` (served to the app by our API) and `catalog.json` (used by the
   AI planner).

## 4. Insights

### Insight 1: Clerical and data-entry work is a larger share of the Philippines' OLI sample

Share of each country's weighted OLI sample, 1 August 2024 [OLI1, OLI2, GEO1]:

| Occupation | Philippines | Indonesia | Malaysia |
|---|---|---|---|
| Creative and multimedia | 52.64% | 77.97% | 61.58% |
| Software development and technology | 23.72% | 16.68% | 29.47% |
| **Clerical and data entry** | **14.13%** | 3.13% | 2.42% |
| Sales and marketing support | 5.20% | 0.40% | 2.72% |
| Professional services | 2.71% | 0.59% | 0.41% |
| Writing and translation | 1.62% | 1.23% | 3.41% |

![Stacked bars comparing within-country weighted OLI occupation shares for the Philippines, Indonesia, and Malaysia on 2024-08-01.](reports/figures/05_oli_philippines_southeast_asia.png)

*Complete six-occupation profiles only; denominator is the sum of observed weighted `num_workers` per country. These are sample shares, not workforce counts [OLI1, OLI2, GEO1].*

![Horizontal bars showing the Philippines' weighted OLI occupation shares on 2024-08-01.](reports/figures/06_oli_filipino_occupation_mix.png)

*Philippines within-sample occupation shares on 2024-08-01; denominator is 130,860.066 weighted units, not a count of Filipino workers [OLI1, OLI2].*

Clerical and data entry work (virtual assistance, data encoding) accounted for 14.13% (about
1 in 7) of the Philippines' weighted OLI sample, compared with 3.13% (about 1 in 30) in
Indonesia and 2.42% (about 1 in 40) in Malaysia.
**CommiLink has no category for it** [PROJECT1].

### Insight 2: About 3 in 10 listings fall outside CommiLink's 4 categories

Of the 1,325 Fiverr records [F1]: Programming 34.1%, Design 14.4%, Writing 11.9%, Video 10.9%,
and **Other 28.7%**. The largest groups outside are **Data** (193 records) and
**Digital Marketing** (169).

![Horizontal bars showing the share of the 1,325 cleaned Fiverr listings in each CommiLink category.](reports/figures/01_category_share.png)

*Category shares use all 1,325 cleaned listings as the denominator; “Other” contains unmapped categories [F1].*

### Insight 3: Basic prices fit the limit, but premium programming work does not

Median package prices in PHP; parenthetical `n` is the non-null price count [F1, FX1]:

| Category | Basic median (n) | Standard median (n) | Premium median (n) | Premium inside ₱50,000 |
|---|---|---|---|---|
| Design | ₱2,244 (191) | ₱6,090 (180) | ₱9,777 (180) | 80.6% (n = 180) |
| Other | ₱2,564 (380) | ₱7,693 (361) | ₱14,104 (361) | 87.3% (n = 361) |
| Programming | ₱6,411 (452) | ₱28,849 (425) | ₱63,788 (425) | **40.5%** (n = 425) |
| Video | ₱3,366 (144) | ₱12,501 (144) | ₱19,233 (144) | 83.3% (n = 144) |
| Writing | ₱4,488 (158) | ₱7,693 (155) | ₱10,899 (155) | 89.7% (n = 155) |

![Boxplots of Basic, Standard, and Premium prices by category on a logarithmic PHP scale.](reports/figures/03_price_by_tier.png)

*Dashed lines mark the ₱50 and ₱50,000 limits; boxplot outliers are hidden. The chart includes Other as well as the four named categories [F1, FX1].*

93.6% to 99.4% of basic packages fit the ₱50 to ₱50,000 limit. For premium Programming
listings, approximately **59.5% (n = 425)** of the sampled premium packages exceed the
₱50,000 cap [F1, FX1].

### Insight 4: Star ratings alone provide limited differentiation

The median rating is **4.9 stars** and the median review count is 45 [F1], so almost every seller
looks the same by stars alone: a 5.0 from 1 review looks better than a 4.9 from hundreds.
The trust score weighs ratings by their number of reviews. 69 records (5.2%) have no reviews
and would show no meaningful rating.

![Side-by-side histograms of star ratings and Bayesian trust scores for the cleaned Fiverr listings.](reports/figures/02_rating_vs_trust.png)

*Rating and trust-score distributions for 1,325 cleaned listings; the Bayesian score uses C = 20 and prior mean 4.9033. No-review listings receive the prior score [F1].*

### Insight 5: The 60-day delivery limit fits

Median delivery is 3, 5 and 7 days for basic, standard and premium packages [F1]. All basic and
standard packages fit within 60 days. The notebook's computed `days_ok` limit-check results
show that 99.1% of available Programming premium packages and 100% in each other category
meet the 1–60-day limit [F1]. The denominator is listings with both price and delivery data
available for that tier; these percentages come from the limit-check table, not from the
boxplot, which hides outliers.

![Boxplots of delivery days for Basic, Standard, and Premium packages.](reports/figures/04_delivery_days.png)

*The dashed line marks 60 days. Outliers are hidden; use the computed limit-check results in the text above for compliance percentages [F1].*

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

[PROJECT1] CommiLink category and limit configuration: [`src/config.py`](src/config.py).

[F1] Ahad690. *Fiverr Gigs* [Dataset]. Hugging Face, CC BY 4.0.
https://huggingface.co/datasets/Ahad690/fiverr-gigs
Analysis snapshot: `fiverr_gigs_2026-12-08.parquet`, downloaded 2026-12-08; its checksum is recorded in `data/raw_checksums.txt`.

[FX1] Bangko Sentral ng Pilipinas. *Daily Philippine Peso per US Dollar Rate*, 4 December 2026:
₱64.1090 per USD. https://www.bsp.gov.ph/statistics/external/day99_data.aspx

[OLI1] Kässi, O., Stephany, F., and Lehdonvirta, V. Online Labour Index worker data [Dataset].
Figshare. https://doi.org/10.6084/m9.figshare.3761562
Snapshot used: `monthly_wcd_2024-09-02.txt` (observations through 2024-08-01).

[OLI2] Kässi, Otto. *Online Labour Index worker data codebook*. Last updated 2020-11-23
(project-supplied copy). The codebook links to the worker-supplement methodology:
https://ilabour.oii.ox.ac.uk/measuring-the-supply-of-digital-labour-how-the-oli-worker-supplement-is-constructed/

[OLI3] Kässi, O., and Lehdonvirta, V. (2018). Online Labour Index: Measuring the online gig
economy for policy and research. *Technological Forecasting and Social Change, 137*, 241–248.

[OLI4] Stephany, F., Kässi, O., Rani, U., and Lehdonvirta, V. (2021). Online Labour Index 2020:
New ways to measure the world's remote freelancing market. *Big Data & Society, 8*.
https://arxiv.org/abs/2105.09148

[GEO1] `Countries_continents_regions.txt`, project-supplied country/region lookup used by
`02_oli_eda.ipynb`; checksum recorded in `data/raw_checksums.txt`. **MANUAL CONFIRMATION
REQUIRED:** upstream publisher/source and release details are not present in the project.

[OLI5] Online Labour Observatory (ILO and Oxford Internet Institute).
https://onlinelabourobservatory.org/

[UN1] United Nations. *Goal 8: Decent Work and Economic Growth*.
https://sdgs.un.org/goals/goal8
