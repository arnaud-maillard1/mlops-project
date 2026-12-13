## Evaluation of `summary-v3`

**Change:** `generation`, so comparison with the production version.

### Pass rate

| | Production (`summary-v2`) | Candidate (`summary-v3`) | Difference | p-value |
|---|---|---|---|---|
| **All criteria** | 88 % | 100 % | +12 pts (+2 / -0) | 0.500 |
| `fidelity` | 88 % | 100 % | +12 pts (+2 / -0) | 0.500 |
| `coverage` | 100 % | 100 % | +0 pts (+0 / -0) | 1.000 |
| `length` | 100 % | 100 % | +0 pts (+0 / -0) | 1.000 |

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
| Candidate | `summary-v3` at `7c65ec0` |
| Production (vN) | `summary-v2` at `f76c4e1` |
| Served model | `cyankiwi/Qwen3.8-Flash-Next-AWQ-INT4` |
| Dataset | `v2` |
| Seed | not set |
| Workflow run | [link](https://github.com/arnaud-maillard1/mlops-project/actions/runs/49103437471) |
