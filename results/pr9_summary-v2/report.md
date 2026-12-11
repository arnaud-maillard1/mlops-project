## Evaluation of `summary-v2`

**Change:** `generation`, so comparison with the production version.

### Pass rate

| | Production (`summary-v1`) | Candidate (`summary-v2`) | Difference | p-value |
|---|---|---|---|---|
| **All criteria** | 19 % | 88 % | +69 pts (+11 / -0) | 0.001 |
| `fidelity` | 81 % | 88 % | +6 pts (+2 / -1) | 1.000 |
| `coverage` | 81 % | 100 % | +19 pts (+3 / -0) | 0.250 |
| `length` | 19 % | 100 % | +81 pts (+13 / -0) | 0.000 |

16 paired cases, McNemar exact, two-sided: +gained / -lost are the cases that pass only with the candidate / only with the production version.

### Judge validation (`judge-v3`, kappa ≥ 0.6)

| Criterion | Cohen's kappa | 95 % CI | Agreement |
|---|---|---|---|
| `fidelity` | 0.60 | [0.08, 1.00] | 88 % |
| `coverage` | 0.67 | [0.25, 1.00] | 88 % |
| `length` | 1.00 | [1.00, 1.00] | 100 % |

### Run

| | |
|---|---|
| Candidate | `summary-v2` at `fb9674c` |
| Production (vN) | `summary-v1` at `04359ab` |
| Served model | `cyankiwi/Qwen3.8-Flash-Next-AWQ-INT4` |
| Dataset | `v2` |
| Seed | not set |
| Workflow run | [link](https://github.com/arnaud-maillard1/mlops-project/actions/runs/48790460943) |
