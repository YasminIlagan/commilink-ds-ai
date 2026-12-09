# Planner experiment results

Catalog: 2222 options (762 deduplicated listings, 13 kinds of work). Requests: 200 frozen (100 with a 3 to 8 day deadline), 183 solvable.

| Algorithm | Same feasibility as brute force | Optimal plans | Median gap when not optimal | Mean nodes expanded | Mean ms |
|---|---|---|---|---|---|
| astar | 200/200 | 183/183 | 0.0% | 3.3 | 0.296 |
| ucs | 200/200 | 183/183 | 0.0% | 4.1 | 0.292 |
| greedy | 200/200 | 179/183 | 24.3% | 3.2 | 0.294 |
