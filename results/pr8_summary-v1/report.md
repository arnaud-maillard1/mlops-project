## Evaluation of `summary-v1`

**Change:** `dataset`, so dataset checks and judge validation, then new baseline (no comparison).

### Pass rate

| | `summary-v1` |
|---|---|
| **All criteria** | 19 % |
| `fidelity` | 81 % |
| `coverage` | 81 % |
| `length` | 19 % |

16 cases. New baseline: later generation changes are compared with it.

### Judge validation (`judge-v3`, kappa ≥ 0.6)

| Criterion | Cohen's kappa | 95 % CI | Agreement |
|---|---|---|---|
| `fidelity` | 0.60 | [0.08, 1.00] | 88 % |
| `coverage` | 0.67 | [0.25, 1.00] | 88 % |
| `length` | 1.00 | [1.00, 1.00] | 100 % |

### Run

| | |
|---|---|
| Candidate | `summary-v1` at `1723183` |
| Production (vN) | `summary-v1` at `f34d1d6` |
| Served model | `cyankiwi/Qwen3.8-Flash-Next-AWQ-INT4` |
| Dataset | `v2` |
| Seed | not set |
| Workflow run | [link](https://github.com/arnaud-maillard1/mlops-project/actions/runs/48572197467) |
