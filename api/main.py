"""Planner service for the CommiLink app.

Run from the repo root:   uvicorn api.main:app --host 0.0.0.0 --port 8000
The Flutter app calls:    GET  http://<host>:8000/steps
                          POST http://<host>:8000/plan
"""
import sys
from pathlib import Path
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "ai"))
from planner import Request, plan, ALGORITHMS
from planner.search import load_catalog

CATALOG = ROOT / "ai" / "data" / "catalog.json"
app = FastAPI(title="CommiLink Project Planner")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])
_catalog = None


def catalog():
    global _catalog
    if _catalog is None:
        if not CATALOG.exists():
            raise HTTPException(503, "ai/data/catalog.json not found")
        _catalog = load_catalog(CATALOG)
    return _catalog


class PlanRequest(BaseModel):
    steps: list[str] = Field(..., min_length=1, max_length=6)
    budget: float = Field(..., gt=0, allow_inf_nan=False)
    deadline: int = Field(..., ge=1, le=60)
    min_trust: float = Field(4.5, ge=0, le=5)
    min_reviews: int = Field(5, ge=0)
    objective: str = Field("cheapest", pattern="^(most_trusted|cheapest)$")
    algorithm: str = "astar"


@app.get("/health")
def health():
    return {"ok": True}


@app.get("/steps")
def steps():
    """Kinds of work the planner can plan, for the app's dropdown."""
    return sorted({o.step for o in catalog()})


@app.post("/plan")
def make_plan(body: PlanRequest):
    if body.algorithm not in ALGORITHMS or body.algorithm == "brute_force":
        raise HTTPException(400, "algorithm must be astar, ucs or greedy")
    req = Request(body.steps, body.budget, body.deadline, min_trust=body.min_trust,
                  min_reviews=body.min_reviews, objective=body.objective)
    return plan(req, catalog(), body.algorithm)
