# AI video script · CommiLink Project Planner

**Target length:** about 9:30 (allowed 8 to 10 minutes) · **Presenter:** one person
**Format:** read the quoted lines aloud. **Show** lines are what is on screen. Times are targets; spoken parts run at about 140 words a minute, so the rest is pauses for diagrams and the demo.

Before recording:
- [ ] Start the planner service: `uvicorn api.main:app --host 0.0.0.0 --port 8000`
- [ ] Run the app on the Android emulator and sign in (or use `flutter run -t lib/commilink_demo.dart`)
- [ ] Open the repo README on GitHub in a browser tab, scrolled to the top
- [ ] Open `ai/planner/search.py` in VS Code with a large font
- [ ] Keep `api/samples/plan_demo.json` ready in case the live demo fails

---

## 0:00–0:45 · 1. Mika's launch

**Show** · Title card: *CommiLink Project Planner · A\* search · Marc Santiago, Francine Alvarez, Yasmin Ilagan*. Then three task cards appear one by one, **Logo → Website → Explainer video**, with **₱30,000 · 3 days** underneath.

> Meet Mika. She is an example client, a small business owner getting ready for a launch. She needs three things done in order: a logo first, then a website that uses that logo, then a short explainer video. She has thirty thousand pesos, and she needs everything in three days.
>
> CommiLink, the freelance app built by our 3rd-year partner team, already handles payments through escrow. But to plan Mika's launch, she would still have to compare listings one task at a time and add up prices and delivery days herself. For our AI project, we asked: can the app plan the whole project for her?

## 0:45–1:40 · 2. Why this needs search

**Show** · Three columns of package cards (logo, website, explainer). Count up to **133 × 112 × 138 = 2,055,648 combinations**. Then highlight the two limits: **₱30,000** and **3 days**.

> Our catalog has 133 logo packages, 112 website packages and 138 explainer packages. Each package has a price, a delivery time, and a seller rating. That gives over two million possible combinations for Mika's three tasks alone.
>
> Most of them break her budget or her deadline. Among the ones that fit, we want the cheapest, and we only want sellers she can trust: a weighted rating of at least 4.5 and at least five reviews.
>
> The packages come from our Data Science project, which cleaned a public Fiverr dataset into 2,222 packages across 13 kinds of work. CommiLink doesn't have enough live listings yet, so this sample stands in for its catalog. It uses the same fields a CommiLink service has.

## 1:40–2:50 · 3. Choosing the algorithm

**Show** · README section *Why A\**, the three-row comparison table. Highlight each row as it is mentioned.

> Picking one package per task, while keeping the total time and the total price under limits, is a resource-constrained shortest path problem. Think of each partial plan as a point on a path, each package choice as a step that costs money, and a complete plan as the destination.
>
> We compared three classic search methods. Uniform-cost search always expands the partial plan that has spent the least so far. It always finds the cheapest plan, but it doesn't look ahead. Greedy best-first search expands the plan that looks closest to done. It is fast, but it can settle for a more expensive plan.
>
> A-star, introduced by Hart, Nilsson and Raphael in 1968, combines both. It ranks each partial plan by what it has spent plus an estimate of what is left. As long as that estimate never overstates the remaining cost, A-star still guarantees the cheapest plan. That is why the app uses A-star, and we kept the other two only to compare against.

## 2:50–4:50 · 4. How A\* plans Mika's project

**Show** · README formulation table. Then the *Mika's search, step by step* diagram, revealing one box at a time.

> Here is how we set it up. A state records which tasks are assigned so far, the days used and the money spent. An action picks a listing and a package tier for the next task. g of n is the money spent so far. h of n, our estimate, adds up the cheapest eligible price for every task that is still unassigned. A-star always expands the partial plan with the lowest f, which is g plus h.
>
> Before searching, the planner filters. It keeps only trusted sellers, only packages that fit the budget and deadline on their own, and it drops any package that another package for the same task beats on both price and speed. For Mika, two million combinations shrink to one logo package, one website package and three explainer packages.
>
> Now watch the search. At the start, nothing is spent, so g is zero. h adds the cheapest logo, the cheapest website and the cheapest explainer: three thousand five hundred twenty-five pesos and ninety-nine centavos. A-star adds the logo, then the website. f stays the same, because each time money moves from h into g.
>
> After the website, Mika has used two of her three days. The cheapest explainer takes three days, so the total would be five. That branch is cut. The next one takes two days, total four, also cut. Only the one-day explainer fits. A-star takes that complete plan from the queue: six thousand seven hundred thirty-one pesos and forty-four centavos, in exactly three days. It expanded just three partial plans to get there.

## 4:50–5:30 · 5. Why the answer is always the cheapest

**Show** · Open the collapsible *Why the first complete plan A\* takes is always the cheapest* in the README. Highlight **admissible** and **consistent**.

> Why can we trust that answer? Every task that isn't assigned yet still has to be paid for, and it can't cost less than its cheapest package. So our estimate never overstates the remaining cost. That makes it admissible. And each choice lowers the estimate by at most the price we just paid, so f never goes down along a path. That makes it consistent. With a consistent estimate, the first complete plan A-star takes from its queue is guaranteed to be the cheapest one. That is what our earlier estimate of three thousand five hundred pesos showed: it was lower than the real cost, never higher.

## 5:30–6:30 · 6. The implementation

**Show** · VS Code, `ai/planner/search.py`. Scroll to `_candidates` (the filter), then `_search` (the `heapq` priority queue and the pruning check), then the three one-line functions `astar`, `ucs` and `greedy`. Briefly show `ai/tests/test_planner.py` and a terminal running `pytest` with **6 passed**.

> The planner is written in plain Python with no AI libraries. This function is the filter. This is the search loop: a priority queue ordered by f. Each time, it takes the cheapest-looking partial plan, stops if every task is assigned, and otherwise adds the next task's packages, skipping any that can't meet the deadline or budget even with the fastest or cheapest packages left.
>
> Uniform-cost, greedy and A-star share this exact loop. Uniform-cost just sets h to zero, and greedy ignores g. That keeps our comparison fair. Prices are counted in whole centavos, so a plan that costs exactly the budget still counts. Our six tests check the results against brute force on generated catalogs, the rating filters, and that exact-budget case.

## 6:30–7:40 · 7. What the benchmark showed

**Show** · README *Results* section: the chart, then the table. Highlight **183 of 183**, **179 of 183**, **3.3** and **4.1**. Then the note box about the filter.

> To test the planner, we generated two hundred client requests from the catalog, two to five tasks each, half with tight deadlines of three to eight days. We froze them before running anything. One hundred eighty-three of them have a plan that fits. To check every answer, we also tried every combination left after the filter.
>
> A-star and uniform-cost search found the cheapest plan in all one hundred eighty-three. Greedy missed it in four. In the worst case it picked a plan for about seven thousand three hundred seventy pesos when about four thousand eight hundred was possible.
>
> A-star explored about twenty percent fewer partial plans than uniform-cost search, 3.3 against 4.1 on average, and every method answered in well under a millisecond. The gap is small because the filter does most of the work: it leaves about one package per task. On a bigger live catalog, that gap is where A-star would matter more.

## 7:40–9:05 · 8. Inside the CommiLink app

**Show** · README integration diagram for a few seconds. Then the app: open the side menu, tap **Project planner**. Add **Logo Design**, **Website Development**, **Animated Explainers** with **Add task**. Enter **30000** and **3**, tap **Plan project**. Hold on the result and scroll through the three package cards. Change only the deadline to **2**, tap **Plan project** again, and hold on **No plan found**.

> Here is how it fits into the app. The Project Planner screen sends Mika's tasks, budget and deadline to our planner service. The service runs A-star on the catalog and sends back the cheapest plan.
>
> Let's run it. From the side menu, I open Project planner. I add logo design, website development and an animated explainer, in that order. Budget, thirty thousand. Deadline, three days. Plan project.
>
> Here is Mika's plan: three basic packages, six thousand seven hundred thirty-one pesos and forty-four centavos, done in three days. Each card shows the tier, price, delivery time, rating and review count, so she can see why each seller was chosen.
>
> Now I'll keep everything the same and give her just two days. No plan found. That's useful too. Before she books anyone, Mika knows she has to move her launch or change what she needs.

**Backup** · If the live demo fails, send the same request in the service docs at `localhost:8000/docs` and label it *Local API demonstration*, or show `api/samples/plan_demo.json` labelled *Saved API response*.

## 9:05–9:40 · 9. Limits and next steps

**Show** · README *Limitations* list.

> A few limits. Our catalog is a sample of Fiverr packages, not CommiLink's own freelancers. Delivery times are what sellers advertise, and we assume tasks run one after another. Our test requests are generated, not collected from real clients. The next step is to connect the planner to CommiLink's live service listings and test it with real clients.

## 9:40–10:00 · 10. Close

**Show** · Mika's three task cards with the ₱6,731.44 · 3 days result. Then the references and repo link, held until the end.

> Mika came in with three separate tasks. A-star turned them into one plan that fits her budget and her deadline, and it is guaranteed to be the cheapest. Thank you.

**References on screen:**
- Hart, P. E., Nilsson, N. J., & Raphael, B. (1968). A formal basis for the heuristic determination of minimum cost paths. *IEEE Transactions on Systems Science and Cybernetics, 4*(2), 100–107.
- Russell, S., & Norvig, P. (2020). *Artificial intelligence: A modern approach* (4th ed.). Pearson.
- Ahad690. *Fiverr Gigs* [Dataset]. Hugging Face. CC BY 4.0.
- Repo: github.com/santiagomarc/commilink-ai
