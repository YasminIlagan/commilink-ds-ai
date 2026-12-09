"""Experiments for the A* Project Planner.

Run from the repo root:   python ai/experiments/run_experiments.py

1. Make 200 client requests from the real catalog (ds/data/processed/catalog.json)
   and freeze them in requests.json before any search runs. If requests.json
   already exists it is reused, so every rerun uses the same requests.
2. Solve each request with A*, and with uniform-cost search (UCS) and greedy
   best-first search as comparisons, and check them against brute force (the
   true optimum).

Writes results.json and results.md next to this file.
"""
from __future__ import annotations
import json, random, statistics, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT / "ai"))
from planner import Option, Request, plan                           # noqa: E402
from planner.search import load_catalog                             # noqa: E402

SEED = 42
N_REQUESTS = 200
CATALOG = ROOT / "ds" / "data" / "processed" / "catalog.json"
REQUESTS = HERE / "requests.json"


def make_requests(catalog: list[Option]) -> list[dict]:
    """Random multi-step projects. Half get a tight deadline (3 to 8 days)."""
    rnd = random.Random(SEED)
    steps = sorted({o.step for o in catalog})
    reqs = []
    for i in range(N_REQUESTS):
        k = rnd.randint(2, 5)
        chosen = rnd.sample(steps, k)
        deadline = rnd.randint(3, 8) if i % 2 == 0 else rnd.randint(9, 30)
        budget = rnd.choice([10_000, 20_000, 30_000, 50_000, 100_000])
        reqs.append({"id": i, "steps": chosen, "budget": budget, "deadline": deadline})
    return reqs


def to_request(r: dict) -> Request:
    return Request(r["steps"], r["budget"], r["deadline"])


def compare(catalog, reqs) -> dict:
    rows = []
    for r in reqs:
        req = to_request(r)
        bf = plan(req, catalog, "brute_force")
        row = {"id": r["id"], "steps": len(r["steps"]), "tight": r["deadline"] <= 8,
               "found": bf["found"], "optimum": bf.get("cost")}
        for alg in ("astar", "ucs", "greedy"):
            res = plan(req, catalog, alg)
            row[alg] = {"found": res["found"], "cost": res.get("cost"),
                        "expanded": res["expanded"], "ms": res.get("ms", 0.0)}
        rows.append(row)

    summary = {}
    solvable = [x for x in rows if x["found"]]
    for alg in ("astar", "ucs", "greedy"):
        same_found = sum(x[alg]["found"] == x["found"] for x in rows)
        optimal = [x for x in solvable if x[alg]["found"] and abs(x[alg]["cost"] - x["optimum"]) < 1e-6]
        gaps = [100 * (x[alg]["cost"] - x["optimum"]) / x["optimum"]
                for x in solvable if x[alg]["found"] and x[alg]["cost"] - x["optimum"] > 1e-6]
        summary[alg] = {
            "same_feasibility_as_brute_force": f"{same_found}/{len(rows)}",
            "optimal_plans": f"{len(optimal)}/{len(solvable)}",
            "non_optimal_plans": len(gaps),
            "median_cost_gap_pct_when_not_optimal": round(statistics.median(gaps), 1) if gaps else 0.0,
            "mean_nodes_expanded": round(statistics.mean(x[alg]["expanded"] for x in rows), 1),
            "mean_ms": round(statistics.mean(x[alg]["ms"] for x in rows), 3),
        }
    return {"requests": len(rows), "solvable": len(solvable),
            "tight_deadline_requests": sum(x["tight"] for x in rows), "by_algorithm": summary}


def main():
    catalog = load_catalog(CATALOG)
    if REQUESTS.exists():
        reqs = json.loads(REQUESTS.read_text())
        print(f"Using frozen requests: {REQUESTS.name} ({len(reqs)})")
    else:
        reqs = make_requests(catalog)
        REQUESTS.write_text(json.dumps(reqs, indent=1))
        print(f"Froze {len(reqs)} requests in {REQUESTS.name}")

    results = {"catalog": {"options": len(catalog), "listings": len({o.listing for o in catalog}),
                           "steps": len({o.step for o in catalog})},
               "filters": {"min_trust": 4.5, "min_reviews": 5, "objective": "cheapest"},
               "comparison": compare(catalog, reqs)}
    (HERE / "results.json").write_text(json.dumps(results, indent=1))
    (HERE / "results.md").write_text(to_markdown(results))
    print(to_markdown(results))


def to_markdown(r: dict) -> str:
    c = r["comparison"]
    lines = ["# Planner experiment results", "",
             f"Catalog: {r['catalog']['options']} options ({r['catalog']['listings']} deduplicated listings, "
             f"{r['catalog']['steps']} kinds of work). Requests: {c['requests']} frozen "
             f"({c['tight_deadline_requests']} with a 3 to 8 day deadline), {c['solvable']} solvable.", "",
             "| Algorithm | Same feasibility as brute force | Optimal plans | Median gap when not optimal | Mean nodes expanded | Mean ms |",
             "|---|---|---|---|---|---|"]
    for alg, v in c["by_algorithm"].items():
        lines.append(f"| {alg} | {v['same_feasibility_as_brute_force']} | {v['optimal_plans']} | "
                     f"{v['median_cost_gap_pct_when_not_optimal']}% | {v['mean_nodes_expanded']} | {v['mean_ms']} |")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    main()
