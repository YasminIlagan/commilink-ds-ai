"""Draw the benchmark chart used in the README.

Run from the repo root after run_experiments.py:
    python ai/experiments/plot_results.py
Reads results.json and writes results.png next to this file.
"""
import json
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = Path(__file__).resolve().parent
WINE, PEACH, INK, SOFT, GRID = "#650C2C", "#EFB988", "#2A0714", "#6E4E58", "#EBD9D5"
NAMES = {"astar": "A*", "ucs": "Uniform-cost", "greedy": "Greedy best-first"}

res = json.loads((HERE / "results.json").read_text())["comparison"]
algs = ["greedy", "ucs", "astar"]                      # bottom to top, A* on top
missed = [res["by_algorithm"][a]["non_optimal_plans"] for a in algs]
feasible = res["solvable"]
explored = [res["by_algorithm"][a]["mean_nodes_expanded"] for a in algs]
colors = [PEACH, PEACH, WINE]
labels = [NAMES[a] for a in algs]

plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 11, "text.color": INK,
                     "axes.labelcolor": SOFT, "xtick.color": SOFT, "ytick.color": INK})
fig, axes = plt.subplots(1, 2, figsize=(10, 3.0), dpi=200)

panels = [
    (axes[0], missed, f"Missed the cheapest plan (of {feasible})", lambda v: str(v), (0, 5)),
    (axes[1], explored, "Partial plans explored (mean)", lambda v: f"{v:.1f}", (0, 5)),
]
for ax, values, title, fmt, xlim in panels:
    bars = ax.barh(labels, values, color=colors, height=0.6)
    ax.set_xlim(*xlim)
    ax.set_title(title, loc="left", fontsize=11.5, fontweight="bold", color=INK, pad=10)
    for bar, v in zip(bars, values):
        ax.text(bar.get_width() + (xlim[1] - xlim[0]) * 0.015, bar.get_y() + bar.get_height() / 2,
                fmt(v), va="center", fontsize=11, color=INK, fontweight="bold")
    ax.xaxis.grid(True, color=GRID); ax.set_axisbelow(True)
    for side in ("top", "right", "left"):
        ax.spines[side].set_visible(False)
    ax.spines["bottom"].set_color(GRID)
    ax.tick_params(axis="y", length=0)

fig.text(0.01, -0.03, f"{res['requests']} frozen client requests; {feasible} have a plan within budget "
         "and deadline. Lower is better in both charts.", fontsize=9, color=SOFT)
plt.tight_layout()
fig.savefig(HERE / "results.png", bbox_inches="tight", facecolor="white")
print("wrote", HERE / "results.png")
