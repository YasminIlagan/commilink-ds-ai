# AI: A* Project Planner for CommiLink

Francine Alvarez, Yasmin Ilagan and Marc Santiago (4th year, BS Computer Science, BatStateU).
Built on CommiLink, the 3rd years' freelance commission app (Banaag, Bituin and Resaba).

## 1. The task in the app

A small business owner often needs several services in order: a logo, then social media
graphics that use it, then a website or an explainer video. In CommiLink today they would
compare listings one by one for each step and add up prices and delivery days themselves.

The **Project Planner** does this for them. The client lists the steps, a budget and a
deadline. The planner returns the **cheapest set of listings and package tiers** that
fits the deadline and budget, using packages from listings with a weighted rating of at
least 4.5 and at least 5 reviews.

We use **A\* search** (Hart, Nilsson and Raphael, 1968), a classical search algorithm.

## 2. Why A\*

Choosing one listing per step, with a total time limit and a total budget, is a
**resource-constrained shortest path problem**: the same kind of problem as finding the
cheapest route that arrives before a set time. Each partial plan is a node, each choice of
listing is an edge whose cost is its price, and the goal is a full plan.

A\* prioritizes partial plans using their current cost plus a lower bound on the remaining
cost. In this planner, that lower bound helps A\* reach an optimal goal while expanding fewer
partial plans than uniform-cost search on average. Greedy best-first search uses only the
lower bound and can return a more expensive valid plan.

## 3. Formulation

The steps are done one after another, so a plan's total time is the sum of its delivery days.
The planner adds prices and checks budgets in whole centavos, so an exact-budget plan is
eligible. Requests and responses express money in pesos.

| Search element | In the planner |
|---|---|
| State | Steps already assigned, days used, pesos spent |
| Action | Pick a listing and package tier (basic, standard or premium) for the next step |
| Path cost g(n) | Pesos spent so far |
| Heuristic h(n) | Sum of the cheapest eligible price for each remaining step |
| Goal test | Every step assigned, total days within the deadline, total price within the budget |
| Pruning | Drop a branch when days used plus the fastest remaining options exceed the deadline, or pesos spent plus the cheapest remaining options exceed the budget |

**Admissibility.** Each remaining step must cost at least its cheapest eligible option, so
h(n) is never more than the true remaining cost. h(n) also drops by at most the price of the
option just chosen, so it is *consistent*. With f(n) = g(n) + h(n), A\* therefore returns a
cheapest valid plan (Russell and Norvig, 2020, ch. 3).

## 4. Implementation

| File | What it does |
|---|---|
| `ai/planner/search.py` | A\* for the app, plus uniform-cost search, greedy best-first search and brute force for comparison |
| `ai/tests/test_planner.py` | Checks results on 40 generated catalogs, rating and review filters, and exact-budget boundaries |
| `ai/experiments/run_experiments.py` | Runs the frozen benchmark and writes `results.json` and `results.md` |
| `ai/experiments/requests.json` | The 200 client requests, frozen before any search ran |
| `api/main.py` | Exposes `GET /steps` and `POST /plan` to Flutter |
| `lib/screens/project_planner_screen.dart` | The Project Planner screen in the CommiLink app |

How the search works (`_search` in `search.py`):

1. **Filter.** For each step, keep listings that pass the trust filters and could fit alone.
   Drop any option that is no better on price, days and cost than another option of the
   same step (it can never be part of a better plan).
2. **Search.** Keep a priority queue ordered by f(n) = g(n) + h(n). Pop the lowest f; if every
   step is assigned, that plan is the answer. Otherwise add one child per option for the next
   step, skipping children that cannot meet the deadline or budget.
3. **Skip repeats.** At each depth, skip a partial plan if another one already used no more
   days, no more pesos and had no higher cost.

Uniform-cost search uses the same loop with h(n) = 0. Greedy uses only h(n) for its queue priority.

## 5. Integration with the app

```
Fiverr Gigs data ──► ds/ pipeline (clean, trust score) ──► catalog.json
                                                              │
CommiLink app (Flutter) ── POST /plan ──► api/main.py ──► A* (ai/planner)
        ▲                                                     │
        └──────────────────── cheapest plan ◄─────────────────┘
```

* The Data Science pipeline exports `ds/data/processed/catalog.json`: 2,222 options
  (762 deduplicated listings × up to 3 tiers) across the 13 kinds of work with at least
  30 listings.
* `api/main.py` loads the catalog and runs A\* for each request.
* The Project Planner screen (side menu → **Project planner**) sends the steps, budget and
  deadline, then shows the plan.

The demo displays sample Fiverr packages. The user reviews the result in the planner screen.
Booking a CommiLink freelancer would require a separate integration with the live catalog and order flow.

## 6. How to run

```bash
python -m pip install fastapi uvicorn pytest
python -m pytest -q ai/tests
python ai/experiments/run_experiments.py
python -m uvicorn api.main:app --host 127.0.0.1 --port 8000
```

Use Android for the checked-in Flutter project. See the [app and API setup](../README.md)
for the emulator and physical-device commands. With the API running, try this request
from a second terminal.

```bash
curl -X POST http://localhost:8000/plan -H "Content-Type: application/json" \
  -d '{"steps":["Logo Design","Website Development","Animated Explainers"],"budget":30000,"deadline":3}'
```

The [saved response](../api/samples/plan_demo.json) shows PHP 6,731.44 in 3 days. To
reproduce the boundary check, use `6731.44` for the budget, then try `6731.43`.

## 7. Results

200 client requests generated from the real catalog (2 to 5 steps each; half with a tight
3 to 8 day deadline), frozen before any run. Of these, 183 have a valid plan. The exhaustive
comparison tries every combination of eligible options remaining after the shared dominance
filter. Removing dominated options preserves the minimum achievable cost because each removed
option can be replaced by one for the same step with equal or better cost and delivery time.

| Algorithm | Same answer on whether a plan exists | Cheapest plan found | Mean partial plans expanded |
|---|---|---|---|
| **A\*** | 200/200 | **183/183** | 3.3 |
| Uniform-cost search | 200/200 | 183/183 | 4.1 |
| Greedy best-first | 200/200 | 179/183 | 3.2 |

* **A\* and uniform-cost search both found the minimum cost for all 183 feasible requests.**
* **Greedy missed it in 4 requests** (in one of them by only PHP 0.01). In one 5-step request with a 6-day deadline, greedy
  chose a PHP 7,372.52 plan when PHP 4,808.15 was possible (53% more). When greedy was
  wrong, the median overpayment was 24.3%.
* A\* expanded about 20% fewer partial plans than uniform-cost search on average.
  The measured runtimes were similar and depend on the machine.

**Why the difference from uniform-cost search is small.** Before the search, the filter keeps
only trusted sellers and drops options that are no better on price and days than another
option of the same step. On the real catalog this leaves a median of **1 option per step**
(at most 3) out of a median of 133. The search tree is then very small, so A\*'s heuristic
has few partial plans to skip. The filter is the same for every algorithm, so the comparison
stays fair, and A\* still guarantees the cheapest plan where greedy does not.

## 8. Limitations

* The catalog is a cleaned sample of Fiverr listings (1,325 deduplicated records, 762 used),
  not CommiLink's own freelancers or Philippine market prices. With so few options left
  after filtering, this catalog does not show A\*'s advantage over uniform-cost search at
  scale.
* Delivery days are advertised, not measured; steps are assumed to run one after another.
* The trust score is a Bayesian average of star ratings (C = 20), not a measured
  probability of on-time delivery.
* The 200 requests are generated, not collected from real clients.

## 9. References

Dechter, R., and Pearl, J. (1985). Generalized best-first search strategies and the
optimality of A\*. *Journal of the ACM, 32*(3), 505–536.

Hart, P. E., Nilsson, N. J., and Raphael, B. (1968). A formal basis for the heuristic
determination of minimum cost paths. *IEEE Transactions on Systems Science and
Cybernetics, 4*(2), 100–107.

Irnich, S., and Desaulniers, G. (2005). Shortest path problems with resource constraints.
In G. Desaulniers, J. Desrosiers and M. M. Solomon (Eds.), *Column generation*
(pp. 33–65). Springer.

Russell, S., and Norvig, P. (2020). *Artificial intelligence: A modern approach* (4th ed.).
Pearson.

Ahad690. *Fiverr Gigs* [Dataset]. Hugging Face, CC BY 4.0.
https://huggingface.co/datasets/Ahad690/fiverr-gigs
