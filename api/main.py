"""CommiLink Insights + Planner service.

Run from the repo root:   uvicorn api.main:app --host 0.0.0.0 --port 8000 --reload
The Flutter app calls:    GET  http://<laptop-ip>:8000/insights
                          POST http://<laptop-ip>:8000/plan
"""
import json, sys
from pathlib import Path
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "ai"))
from planner import Request, plan, deadline_saver, ALGORITHMS
from planner.search import load_catalog

PROCESSED = ROOT / "ds" / "data" / "processed"
app = FastAPI(title="CommiLink Insights + Planner")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])
_catalog = None


def catalog():
    global _catalog
    if _catalog is None:
        path = PROCESSED / "catalog.json"
        if not path.exists():
            raise HTTPException(503, "catalog.json not found; run the ds notebook export first")
        _catalog = load_catalog(path)
    return _catalog


class PlanRequest(BaseModel):
    steps: list[str] = Field(..., min_length=1, max_length=6)
    budget: float = Field(..., gt=0)
    deadline: int = Field(..., ge=1, le=60)
    min_trust: float = Field(4.5, ge=0, le=5)
    min_reviews: int = Field(5, ge=0)
    objective: str = Field("cheapest", pattern="^(most_trusted|cheapest)$")
    algorithm: str = "astar"
    deadline_saver: bool = True     # also plan at deadline +3 and +7 days


@app.get("/health")
def health():
    return {"ok": True}


@app.get("/insights")
def insights():
    path = PROCESSED / "insights.json"
    if not path.exists():
        raise HTTPException(503, "insights.json not found; run the ds notebook export first")
    return json.loads(path.read_text())


@app.get("/steps")
def steps():
    """Subcategories the planner can use, for the app's dropdowns."""
    return sorted({o.step for o in catalog()})


@app.post("/plan")
def make_plan(body: PlanRequest):
    if body.algorithm not in ALGORITHMS or body.algorithm == "brute_force":
        raise HTTPException(400, "algorithm must be astar, ucs or greedy")
    req = Request(body.steps, body.budget, body.deadline, min_trust=body.min_trust,
                  min_reviews=body.min_reviews, objective=body.objective)
    result = plan(req, catalog(), body.algorithm)
    if body.deadline_saver:
        result["deadline_saver"] = deadline_saver(req, catalog(), body.algorithm, base=result)
    return result
