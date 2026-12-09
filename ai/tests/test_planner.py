"""Checks that A* and uniform-cost search find the same optimum as brute force."""
import random, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
from dataclasses import replace
from planner import Option, Request, plan, deadline_saver

STEPS = ["Logo Design", "Social Media Design", "Website Development", "Video Editing"]

def fake_catalog(seed, per_step=12):
    rnd = random.Random(seed); out = []; lid = 0
    for s in STEPS:
        for _ in range(per_step):
            base, d = rnd.uniform(500, 8000), rnd.randint(1, 10); tr = round(rnd.uniform(3.5, 5.0), 2)
            reviews = rnd.choice([0, 2, 5, 40, 300])
            for t, pm, dm in [("basic", 1, 1), ("standard", 2.2, 1.4), ("premium", 4.5, 2)]:
                out.append(Option(lid, f"{s} {lid}", s, t, round(base * pm, 2), max(1, round(d * dm)), tr,
                                  review_count=reviews))
            lid += 1
    return out

def test_optimal_matches_brute_force():
    for seed in range(40):
        rnd = random.Random(seed); cat = fake_catalog(seed)
        steps = rnd.sample(STEPS, rnd.randint(2, 4))
        for obj in ["cheapest", "most_trusted"]:
            req = Request(steps, budget=rnd.uniform(5000, 40000), deadline=rnd.randint(4, 30),
                          min_trust=rnd.choice([0, 4.0, 4.5]), min_reviews=rnd.choice([0, 5]), objective=obj)
            bf = plan(req, cat, "brute_force")
            for alg in ["astar", "ucs"]:
                r = plan(req, cat, alg)
                assert r["found"] == bf["found"], (seed, obj, alg)
                if r["found"]:
                    assert abs(r["cost"] - bf["cost"]) < 1e-6, (seed, obj, alg, r["cost"], bf["cost"])
                    assert r["total_days"] <= req.deadline and r["total_price"] <= req.budget

def test_astar_expands_no_more_than_ucs():
    cat = fake_catalog(7, per_step=40)
    req = Request(STEPS, budget=30000, deadline=20, min_trust=4.0, min_reviews=0, objective="most_trusted")
    a, u = plan(req, cat, "astar"), plan(req, cat, "ucs")
    assert a["found"] and u["found"] and a["expanded"] <= u["expanded"]

def test_defaults_match_the_plan():
    req = Request(["Logo Design"], budget=1000, deadline=5)
    assert (req.objective, req.min_trust, req.min_reviews) == ("cheapest", 4.5, 5)

def test_filters_are_respected():
    for seed in range(20):
        rnd = random.Random(seed); cat = fake_catalog(seed)
        req = Request(rnd.sample(STEPS, 3), budget=40000, deadline=30, min_trust=4.2, min_reviews=5)
        r = plan(req, cat)
        for o in r.get("steps", []):
            assert o["review_count"] >= 5 and o["trust"] >= 4.2

def test_deadline_saver_never_costs_more():
    for seed in range(40):
        rnd = random.Random(seed); cat = fake_catalog(seed)
        req = Request(rnd.sample(STEPS, rnd.randint(2, 4)), budget=rnd.uniform(5000, 40000),
                      deadline=rnd.randint(3, 20), min_trust=0, min_reviews=0)
        rows = deadline_saver(req, cat)
        assert [r["deadline"] for r in rows] == [req.deadline, req.deadline + 3, req.deadline + 7]
        prices = [r["total_price"] for r in rows if r["found"]]
        assert prices == sorted(prices, reverse=True), (seed, prices)   # never more expensive
        found = [r["found"] for r in rows]
        assert found == sorted(found), (seed, found)                     # once feasible, stays feasible


def test_exact_budget_in_centavos():
    prices = [320.54, 2564.36, 3846.54]
    steps = ["Logo Design", "Website Development", "Animated Explainers"]
    cat = [Option(i, s, s, "basic", prices[i], 1, 4.9, review_count=10)
           for i, s in enumerate(steps)]
    req = Request(steps, budget=6731.44, deadline=3)
    for algorithm in ("astar", "ucs", "greedy", "brute_force"):
        result = plan(req, cat, algorithm)
        assert result["found"] and result["total_price"] == result["cost"] == 6731.44
        assert not plan(replace(req, budget=6731.43), cat, algorithm)["found"]
        assert not plan(replace(req, budget=6731.439), cat, algorithm)["found"]
        assert not plan(replace(req, deadline=2), cat, algorithm)["found"]
        trusted = plan(replace(req, objective="most_trusted"), cat, algorithm)
        assert trusted["found"] and trusted["total_price"] == 6731.44
