"""Project Planner: pick one listing + package tier per step so the whole
project fits the client's budget and deadline, using only trusted sellers
(at least `min_reviews` reviews and a trust score of at least `min_trust`).

Search formulation
  state      : (steps done i, days used, pesos spent)
  action     : choose an option (listing + tier) for step i
  path cost g: sum of costs so far (centavos internally for cheapest, pesos in the response)
  heuristic h: sum over the remaining steps of the cheapest eligible option cost.
               Each remaining step costs at least that much, so h never
               overestimates (admissible) and never drops by more than an
               action costs (consistent) -> A* returns an optimal plan.
  goal       : every step assigned, total days <= deadline, total price <= budget

objective = "cheapest"      cost = price in pesos (default; trust is handled by the filters)
objective = "most_trusted"  cost = 5 - trust   (kept for comparison; on the real data it gains ~0.004 stars)

deadline_saver() reruns the search with a later deadline (+3 and +7 days) so the
client can see what waiting would save. A later deadline only adds feasible
plans, so its cheapest plan can never cost more.
"""
from __future__ import annotations
import heapq, itertools, time
from dataclasses import dataclass, replace
from decimal import Decimal


@dataclass(frozen=True)
class Option:
    listing: int
    title: str
    step: str
    tier: str
    price: float
    days: int
    trust: float
    category: str = ""
    review_count: int = 0


@dataclass
class Request:
    steps: list[str]
    budget: float
    deadline: int
    min_trust: float = 4.5
    min_reviews: int = 5
    objective: str = "cheapest"


def _centavos(price: float) -> int:
    """Catalog prices have already been rounded to two decimal places."""
    return round(price * 100)


def _budget_centavos(budget: float) -> int:
    """Never round a positive input budget up beyond what the client entered."""
    return int(Decimal(str(budget)) * 100)


def _cost(o: Option, objective: str) -> float:
    return _centavos(o.price) if objective == "cheapest" else (5.0 - o.trust) + o.price * 1e-9  # tiny price term breaks ties


def _candidates(req: Request, catalog: list[Option]) -> list[list[Option]] | None:
    """Options per step that pass the trust filter and could fit on their own,
    reduced to the Pareto front on (cost, price, days): an option that is worse
    or equal on all three than another option can never be in a better plan."""
    out = []
    for s in req.steps:
        opts = [o for o in catalog if o.step == s and o.trust >= req.min_trust
                and o.review_count >= req.min_reviews and o.days <= req.deadline and o.price <= req.budget]
        opts.sort(key=lambda o: (_cost(o, req.objective), o.price, o.days))
        front = []
        for o in opts:
            c = _cost(o, req.objective)
            if not any(_cost(f, req.objective) <= c and f.price <= o.price and f.days <= o.days for f in front):
                front.append(o)
        if not front:
            return None
        out.append(front)
    return out


def _search(req: Request, cands: list[list[Option]], use_g: bool, use_h: bool):
    k = len(cands)
    min_cost = [min(_cost(o, req.objective) for o in c) for c in cands]
    budget = _budget_centavos(req.budget)
    min_price = [min(_centavos(o.price) for o in c) for c in cands]
    min_days = [min(o.days for o in c) for c in cands]
    rest_cost = [sum(min_cost[i:]) for i in range(k + 1)]
    rest_price = [sum(min_price[i:]) for i in range(k + 1)]
    rest_days = [sum(min_days[i:]) for i in range(k + 1)]

    counter = itertools.count()                     # tie-breaker so heapq never compares plans
    start = (0, 0, 0)  # step, days, centavos
    frontier = [(rest_cost[0] if use_h else 0.0, next(counter), 0, start, ())]
    labels = {i: [] for i in range(k + 1)}          # non-dominated (days, spent, g) per depth
    expanded = 0
    while frontier:
        f, _, g, (i, days, spent), path = heapq.heappop(frontier)
        if i == k:
            return path, g, expanded
        # skip if a label at this depth is at least as good on days, money and cost
        if any(d <= days and s <= spent and gg <= g for d, s, gg in labels[i]):
            continue
        labels[i].append((days, spent, g))
        expanded += 1
        for o in cands[i]:
            nd, ns, ng = days + o.days, spent + _centavos(o.price), g + _cost(o, req.objective)
            if nd + rest_days[i + 1] > req.deadline or ns + rest_price[i + 1] > budget:
                continue                            # cannot finish on time or within budget
            h = rest_cost[i + 1]
            pr = (ng if use_g else 0.0) + (h if use_h else 0.0)
            heapq.heappush(frontier, (pr, next(counter), ng, (i + 1, nd, ns), path + (o,)))
    return None, None, expanded


def astar(req, cands):  return _search(req, cands, use_g=True,  use_h=True)
def ucs(req, cands):    return _search(req, cands, use_g=True,  use_h=False)
def greedy(req, cands): return _search(req, cands, use_g=False, use_h=True)


def brute_force(req, cands, limit=2_000_000):
    """Ground truth for small instances: try every combination."""
    total = 1
    for c in cands:
        total *= len(c)
    if total > limit:
        return None, None, total
    budget = _budget_centavos(req.budget)
    best, best_g = None, None
    for combo in itertools.product(*cands):
        if sum(o.days for o in combo) <= req.deadline and sum(_centavos(o.price) for o in combo) <= budget:
            g = sum(_cost(o, req.objective) for o in combo)
            if best_g is None or g < best_g:
                best, best_g = combo, g
    return best, best_g, total


ALGORITHMS = {"astar": astar, "ucs": ucs, "greedy": greedy, "brute_force": brute_force}


def plan(req: Request, catalog: list[Option], algorithm: str = "astar") -> dict:
    t0 = time.perf_counter()
    cands = _candidates(req, catalog)
    if cands is None:
        return {"found": False, "reason": "a step has no listing that passes the filters", "expanded": 0}
    path, g, expanded = ALGORITHMS[algorithm](req, cands)
    ms = (time.perf_counter() - t0) * 1000
    if path is None:
        return {"found": False, "reason": "no combination fits the budget and deadline",
                "expanded": expanded, "ms": round(ms, 2)}
    total_price = sum(_centavos(o.price) for o in path) / 100
    cost = total_price if req.objective == "cheapest" else round(g, 6)
    return {"found": True, "algorithm": algorithm, "objective": req.objective,
            "steps": [o.__dict__ for o in path],
            "total_price": total_price,
            "total_days": sum(o.days for o in path),
            "avg_trust": round(sum(o.trust for o in path) / len(path), 3),
            "cost": cost, "expanded": expanded, "ms": round(ms, 2)}


def deadline_saver(req: Request, catalog: list[Option], algorithm: str = "astar",
                   extra_days=(3, 7), base: dict | None = None) -> list[dict]:
    """Cheapest plan at the chosen deadline and at each later deadline, with the saving."""
    base = base or plan(req, catalog, algorithm)
    rows = []
    for extra in (0,) + tuple(extra_days):
        r = base if extra == 0 else plan(replace(req, deadline=req.deadline + extra), catalog, algorithm)
        row = {"deadline": req.deadline + extra, "extra_days": extra, "found": r["found"],
               "total_price": r.get("total_price"), "total_days": r.get("total_days"), "ms": r.get("ms")}
        if base["found"] and r["found"]:
            row["saving"] = round(base["total_price"] - r["total_price"], 2)
        rows.append(row)
    return rows


def load_catalog(path) -> list[Option]:
    import json
    return [Option(**r) for r in json.loads(open(path).read())]
