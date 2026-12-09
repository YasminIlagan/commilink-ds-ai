# AI: A* Project Planner for CommiLink

Francine Alvarez, Yasmin Ilagan and Marc Santiago (4th year, BS Computer Science, BatStateU).
Built on CommiLink, the 3rd years' freelance commission app (Banaag, Bituin and Resaba).

## 1. The task in the app

A small business owner often needs several services in order: a logo, then social media
graphics that use it, then a website or an explainer video. In CommiLink today they would
compare listings one by one for each step and add up prices and delivery days themselves.

The **Project Planner** does this for them. The client lists the steps, a budget and a
deadline. The planner returns the **cheapest set of listings and package tiers** that
finishes before the deadline and stays within the budget, using only **trusted sellers**
(trust score of at least 4.5 and at least 5 reviews). Each step can then become its own
CommiLink order, with payment held in escrow as the app already does.

We use one algorithm, **A\* search** (Hart, Nilsson and Raphael, 1968), as the instructors
asked: an existing search algorithm from class, not machine learning and not a new method.

## 2. Why A\*

Choosing one listing per step, with a total time limit and a total budget, is a
**resource-constrained shortest path problem**: the same kind of problem as finding the
cheapest route that arrives before a set time. Each partial plan is a node, each choice of
listing is an edge whose cost is its price, and the goal is a full plan.

* A\* returns the cheapest plan when its heuristic never overestimates (it is *admissible*),
  so the client is never shown a more expensive plan than necessary.
* Its heuristic lets it skip partial plans that cannot beat the best one found, so it does
  less work than uniform-cost search on the same problem.
* It is well understood and widely used for routing and planning (maps, games, robotics),
  which matches the instructors' focus on applying an existing algorithm to a real task.

Other options we considered: backtracking stops at the first valid plan rather than the
cheapest; local search (hill climbing, genetic algorithms) gives no guarantee of the
cheapest plan; greedy best-first search is fast but can miss the cheapest plan (our
results below show it does).

## 3. Formulation

The steps are done one after another, so a plan's total time is the sum of its delivery days.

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
| `ai/planner/search.py` | A\*, plus uniform-cost search, greedy best-first search and brute force, used only as comparisons in the evaluation |
| `ai/tests/test_planner.py` | Checks that A\* matches brute force on 40 random catalogs and respects the trust filters |
| `ai/experiments/run_experiments.py` | The experiments below; writes `results.json` and `results.md` |
| `ai/experiments/requests.json` | The 200 client requests, frozen before any search ran |
| `api/main.py` | FastAPI service the app calls: `GET /steps`, `POST /plan` |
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

Uniform-cost search is the same loop with h(n) = 0; greedy uses only h(n).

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

Planner results are sample Fiverr listings, not CommiLink freelancers. Turning a plan into
real orders needs the same catalog loaded into the app's services table.

## 6. How to run

```bash
pip install fastapi uvicorn pytest
pytest ai/tests -q                                      # 5 tests
python ai/experiments/run_experiments.py                # writes ai/experiments/results.*
uvicorn api.main:app --host 0.0.0.0 --port 8000         # then run the app
flutter run -d chrome --dart-define=DS_AI_URL=http://localhost:8000
```

Example request:

```bash
curl -X POST http://localhost:8000/plan -H "Content-Type: application/json" \
  -d '{"steps":["Logo Design","Website Development","Animated Explainers"],"budget":30000,"deadline":3}'
```

The saved response is in `api/samples/plan_demo.json`: PHP 6,731.44 in 3 days.

## 7. Results

200 client requests generated from the real catalog (2 to 5 steps each; half with a tight
3 to 8 day deadline), frozen before any run. 183 have a valid plan. Brute force (trying every
combination) gives the true cheapest plan for comparison.

| Algorithm | Same answer on whether a plan exists | Cheapest plan found | Mean partial plans expanded |
|---|---|---|---|
| **A\*** | 200/200 | **183/183** | 3.3 |
| Uniform-cost search | 200/200 | 183/183 | 4.1 |
| Greedy best-first | 200/200 | 179/183 | 3.2 |

* **A\* always found the cheapest plan**, as admissibility guarantees.
* **Greedy missed it in 4 requests** (in one of them by only PHP 0.01). In one 5-step request with a 6-day deadline, greedy
  chose a PHP 7,372.52 plan when PHP 4,808.15 was possible (53% more). When greedy was
  wrong, the median overpayment was 24.3%.
* A\* expanded about 20% fewer partial plans than uniform-cost search, and each search
  takes about 0.3 ms.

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
