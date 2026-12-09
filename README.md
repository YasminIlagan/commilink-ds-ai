<div align="center">

<img src="assets/images/Mark.svg" alt="CommiLink" width="72">

# CommiLink Project Planner

**Which freelancers should a client hire to finish a multi-step project as cheaply as possible,<br>within their budget and deadline?**

<img alt="Python 3.9+" src="https://img.shields.io/badge/Python-3.9%2B-650C2C?logo=python&logoColor=white">
<img alt="Flutter" src="https://img.shields.io/badge/Flutter-Android-650C2C?logo=flutter&logoColor=white">
<img alt="FastAPI" src="https://img.shields.io/badge/FastAPI-planner%20service-650C2C?logo=fastapi&logoColor=white">
<img alt="Algorithm" src="https://img.shields.io/badge/algorithm-A*%20search-EFB988">
<img alt="Tests" src="https://img.shields.io/badge/tests-6%20passing-EFB988">

[The problem](#mikas-problem) · [How it works](#how-the-search-works) · [Results](#results) · [Inside the app](#how-it-fits-into-commilink) · [Run it](#run-it)

</div>

Artificial Intelligence final project, built on **CommiLink**, a freelance commission app made by a 3rd-year Application Development team ([about the base app](#about-the-base-app)). We added a **Project Planner** to the app that uses **A\* search** to put together the cheapest set of service packages for a client's project.

| | |
|---|---|
| **Team** | Marc Santiago, Francine Alvarez, Yasmin Ilagan |
| **Course** | Artificial Intelligence · BS Computer Science, Batangas State University |
| **Partner project** | CommiLink (3rd year, Application Development) |
| **Algorithm** | A\* search (Hart, Nilsson and Raphael, 1968) |
| **Video** | Coming soon |

<br>

## Mika's problem

Mika runs a small business and is preparing for a launch. She needs three things done in order: **a logo**, then **a website** that uses it, then **a short explainer video**. She has **₱30,000** and **three days**.

On CommiLink she would have to open each kind of work, compare listings one by one, and add up prices and delivery days herself. Our catalog has 133 logo packages, 112 website packages and 138 explainer packages, which makes **2,055,648 possible combinations** for her three tasks alone. Many of them break her budget or her deadline, and only one is the cheapest that fits.

## What the planner does

Mika lists her tasks, her budget and her deadline. The planner returns the cheapest combination of packages that fits both, using only sellers with a weighted rating of **at least 4.5** and **at least 5 reviews**.

| Task | Package | Price | Delivery | Rating | Reviews |
|---|---|---:|---:|---:|---:|
| Logo Design | basic | ₱320.54 | 1 day | 4.81 | 264 |
| Website Development | basic | ₱2,564.36 | 1 day | 4.96 | 25 |
| Animated Explainers | basic | ₱3,846.54 | 1 day | 4.90 | 1,607 |
| **Total** | | **₱6,731.44** | **3 days** | | |

If she gives herself only **two days**, the planner tells her that no plan fits, so she knows to move the deadline or drop a task before she books anyone.

<br>

## Why A\*

Choosing one package per task while keeping the total time and the total price within limits is a *resource-constrained shortest path problem*. Each partial plan is a point on a path, each package choice is a step that costs money, and a complete plan is the destination. We compared three classic ways to search such a path:

| Method | Picks the next partial plan by | Always finds the cheapest plan? |
|---|---|---|
| Uniform-cost search | Money spent so far | Yes, but it explores more partial plans |
| Greedy best-first search | Estimated money still to spend | No, it can stop at a pricier plan |
| **A\* search** | **Money spent + estimated money still to spend** | **Yes, and it explores fewer partial plans** |

A\* keeps the guarantee of uniform-cost search and the focus of greedy search, so it is the method the app uses. The other two are kept only for comparison.

## How the search works

Tasks run one after another, so a plan's total time is the sum of its delivery days. Prices are added and compared in whole centavos, so a plan that costs exactly the budget still counts.

| Search part | In the planner |
|---|---|
| **State** | Tasks already assigned, days used, pesos spent |
| **Action** | Pick a listing and package tier (basic, standard or premium) for the next task |
| **Path cost g(n)** | Pesos spent so far |
| **Heuristic h(n)** | Sum of the cheapest eligible price for each task not yet assigned |
| **Priority f(n)** | g(n) + h(n), the lowest goes first |
| **Goal** | Every task assigned, total days ≤ deadline, total price ≤ budget |

The planner works in three stages:

1. **Filter.** Keep packages from sellers rated 4.5 or higher with 5 or more reviews, that fit the budget and deadline on their own. Then drop any package that another package for the same task beats or ties on both price and delivery time, since it can never be part of a cheaper plan.
2. **Search.** Take the partial plan with the lowest f(n) from the queue. If every task is assigned, that is the answer. If not, add one new partial plan for each package of the next task, but skip any that can no longer meet the deadline or budget, even with the fastest or cheapest packages left.
3. **Skip repeats.** Skip a partial plan if another one with the same number of tasks assigned has already used no more days and no more pesos.

### Mika's search, step by step

After the filter, Mika's 2,055,648 combinations are down to **one logo package, one website package and three explainer packages**. A\* then expands just three partial plans:

```mermaid
flowchart TD
    S["<b>Start</b><br>g = ₱0 · h = ₱3,525.99<br>f = ₱3,525.99"]
    L["<b>+ Logo</b> · basic, ₱320.54, 1 day<br>g = ₱320.54 · h = ₱3,205.45<br>f = ₱3,525.99"]
    W["<b>+ Website</b> · basic, ₱2,564.36, 1 day<br>g = ₱2,884.90 · h = ₱641.09<br>f = ₱3,525.99 · 2 days used"]
    E1["Explainer ₱641.09 · 3 days<br>2 + 3 = 5 days ✗"]
    E2["Explainer ₱961.63 · 2 days<br>2 + 2 = 4 days ✗"]
    E3["<b>Explainer ₱3,846.54 · 1 day</b><br>f = ₱6,731.44 · 3 days ✓"]
    S --> L --> W
    W --> E1
    W --> E2
    W --> E3
    classDef keep fill:#FCEEE1,stroke:#650C2C,color:#2A0714
    classDef goal fill:#650C2C,stroke:#650C2C,color:#FFFFFF
    classDef cut fill:#F3E6E3,stroke:#A68A93,color:#6E4E58,stroke-dasharray:4 3
    class S,L,W keep
    class E3 goal
    class E1,E2 cut
```

At the start, h(n) adds up the cheapest eligible package for each task: ₱320.54 + ₱2,564.36 + ₱641.09 = **₱3,525.99**. The real cost turns out to be ₱6,731.44, because the logo and website already use two of her three days. That leaves one day for the explainer, so the two cheaper explainers are cut and only the ₱3,846.54 one-day package fits.

<details>
<summary><b>Why the first complete plan A* takes is always the cheapest</b></summary>
<br>

Every task that is not assigned yet still has to be paid for, and it cannot cost less than its cheapest eligible package. So h(n) never overstates the money still to spend. This property is called being *admissible*.

Choosing a package removes that task from h(n), so h(n) drops by at most the price that was just added to g(n). This means f(n) never decreases along a path, and the heuristic is *consistent*.

With a consistent heuristic, the first complete plan that A\* takes from its queue has the lowest cost of any complete plan (Hart, Nilsson and Raphael, 1968; Russell and Norvig, 2020, ch. 3). The deadline and budget checks only remove plans that could never be valid, so they do not change this.

</details>

<br>

## Results

We generated **200 client requests** from the catalog (2 to 5 tasks each, and half with a tight deadline of 3 to 8 days) and froze them in [`requests.json`](ai/experiments/requests.json) before running any search. **183** of them have a plan that fits.

To check every answer, we also tried every combination of the packages left after the filter. This still gives the true cheapest plan, because each package the filter drops has a replacement that is at least as cheap and at least as fast.

<p align="center">
  <img src="ai/experiments/results.png" alt="A* and uniform-cost search never missed the cheapest plan; greedy missed it 4 times. A* explored 3.3 partial plans on average, uniform-cost 4.1, greedy 3.2." width="820">
</p>

| Method | Found the cheapest plan | Mean partial plans explored | Mean time |
|---|---:|---:|---:|
| **A\*** | **183 of 183** | **3.3** | 0.30 ms |
| Uniform-cost search | 183 of 183 | 4.1 | 0.29 ms |
| Greedy best-first search | 179 of 183 | 3.2 | 0.29 ms |

- **A\* and uniform-cost search** found the cheapest plan every time, and all three methods agreed on which requests had no plan.
- **Greedy** overpaid in 4 requests, by a median of 24.3%. In the worst case, a 5-task request with a 6-day deadline, it chose a ₱7,372.52 plan when ₱4,808.15 was possible.
- **A\* explored about 20% fewer partial plans** than uniform-cost search. Times were similar and depend on the machine.

> [!NOTE]
> The gap between A\* and uniform-cost search is small because the filter does most of the work. Across the 200 requests it leaves a median of **1 package per task** (at most 3), out of a median of 133. With so few choices left, the search tree is tiny. The filter is the same for every method, so the comparison is fair.

All numbers are in [`results.md`](ai/experiments/results.md) and [`results.json`](ai/experiments/results.json).

<br>

## How it fits into CommiLink

```mermaid
flowchart LR
    A["<b>Project Planner screen</b><br>CommiLink app · Flutter"] -- "tasks, budget, deadline<br>POST /plan" --> B["<b>Planner service</b><br>api/main.py · FastAPI"]
    B --> C["<b>A* search</b><br>ai/planner/search.py"]
    D[("<b>catalog.json</b><br>2,222 packages")] --> C
    C -- "cheapest plan" --> A
    classDef app fill:#650C2C,stroke:#650C2C,color:#FFFFFF
    classDef part fill:#FCEEE1,stroke:#650C2C,color:#2A0714
    class A app
    class B,C,D part
```

- **In the app.** The side menu has a **Project planner** item ([`app_drawer.dart`](lib/widgets/app_drawer.dart)) that opens [`project_planner_screen.dart`](lib/screens/project_planner_screen.dart). The screen loads the kinds of work from `GET /steps`, sends the request to `POST /plan` through [`planner_api.dart`](lib/services/planner_api.dart), and shows each chosen package with its tier, price, delivery time, rating and review count.
- **The service.** [`api/main.py`](api/main.py) is a small FastAPI app that loads the catalog once and runs A\* for each request.
- **The data.** The catalog is a cleaned sample of 2,222 Fiverr packages, made by our Data Science project, because CommiLink does not have enough live listings to plan with yet. Each package has the same fields as a CommiLink service (kind of work, price, delivery days, rating), so the planner could read CommiLink's own services once there are enough. See [`ai/data/README.md`](ai/data/README.md) for how it was made.

<br>

## Run it

**1. Start the planner (Python 3.9 or later)**

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python -m pytest -q ai/tests                     # 6 tests
uvicorn api.main:app --host 0.0.0.0 --port 8000
```

Open http://localhost:8000/docs to try it in the browser, or send Mika's request:

```bash
curl -X POST http://localhost:8000/plan -H "Content-Type: application/json" \
  -d '{"steps":["Logo Design","Website Development","Animated Explainers"],"budget":30000,"deadline":3}'
```

**2. Open the app (Flutter, Android)**

Keep the service running and start an Android emulator, then:

```bash
flutter pub get
flutter run -t lib/commilink_demo.dart    # goes straight to the Project Planner
flutter run                               # the full CommiLink app: sign in, then open the side menu
```

> [!TIP]
> The emulator reaches your laptop at `http://10.0.2.2:8000`, which is the default. On a real phone on the same Wi-Fi, add `--dart-define=PLANNER_URL=http://<your-laptop-ip>:8000`.

**3. Rerun the benchmark (optional)**

```bash
python ai/experiments/run_experiments.py    # reuses the frozen requests, rewrites results.md and results.json
python ai/experiments/plot_results.py       # redraws results.png
```

<br>

## Repository map

```
ai/
├── planner/search.py          A* and the comparison methods
├── tests/test_planner.py      checks against brute force, filters and exact budgets
├── experiments/               the 200 frozen requests, benchmark scripts and results
└── data/catalog.json          the 2,222 packages the planner chooses from
api/
├── main.py                    the planner service the app calls
└── samples/plan_demo.json     saved response for Mika's request
lib/
├── screens/project_planner_screen.dart
├── services/planner_api.dart  Flutter client for the planner service
└── commilink_demo.dart        opens the Project Planner without signing in
```

Everything else under `lib/`, `android/` and `supabase/` is the original CommiLink app.

## Limitations

- The catalog is a sample of Fiverr packages, not CommiLink's own freelancers or Philippine market prices.
- Delivery times are what sellers advertise, not measured, and tasks are assumed to run one after another.
- The weighted rating is an average of star ratings, not a measured chance of on-time delivery.
- The 200 test requests are generated, not collected from real clients.
- With so few packages left after filtering, this catalog does not show how much A\* saves over uniform-cost search on larger catalogs.

## References

Dechter, R., & Pearl, J. (1985). Generalized best-first search strategies and the optimality of A\*. *Journal of the ACM, 32*(3), 505–536. https://doi.org/10.1145/3828.3830

Hart, P. E., Nilsson, N. J., & Raphael, B. (1968). A formal basis for the heuristic determination of minimum cost paths. *IEEE Transactions on Systems Science and Cybernetics, 4*(2), 100–107. https://doi.org/10.1109/TSSC.1968.300136

Irnich, S., & Desaulniers, G. (2005). Shortest path problems with resource constraints. In G. Desaulniers, J. Desrosiers, & M. M. Solomon (Eds.), *Column generation* (pp. 33–65). Springer.

Russell, S., & Norvig, P. (2020). *Artificial intelligence: A modern approach* (4th ed.). Pearson.

Ahad690. (n.d.). *Fiverr Gigs* [Dataset]. Hugging Face. CC BY 4.0. https://huggingface.co/datasets/Ahad690/fiverr-gigs

## About the base app

CommiLink is a Flutter and Supabase app for commissioning freelance work, with escrow payments, orders, chat and a wallet. It was built by a 3rd-year Application Development team in [ZhaiSpace/CommiLink](https://github.com/ZhaiSpace/CommiLink), and this repository is a fork of it. Their backend notes are in [`BACKEND_CHANGES.md`](BACKEND_CHANGES.md).
