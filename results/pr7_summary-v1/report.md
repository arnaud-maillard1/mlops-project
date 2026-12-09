## Evaluation of `summary-v1`

**Change:** `dataset`, so dataset checks and judge validation, then new baseline (no comparison).

### Pass rate

| | `summary-v1` |
|---|---|
| **All criteria** | 0 % |
| `fidelity` | 90 % |
| `coverage` | 60 % |
| `length` | 0 % |

10 cases. New baseline: later generation changes are compared with it.

1 case(s) with an unreadable verdict, counted as failures.

### Judge validation (`judge-v3`, kappa ≥ 0.6)

| Criterion | Cohen's kappa | 95 % CI | Agreement |
|---|---|---|---|
| `fidelity` | not measurable | [-1.00, 1.00] | 90 % |
| `coverage` | not measurable | [-0.62, 0.62] | 50 % |
| `length` | not measurable |  | 100 % |

### Run

| | |
|---|---|
| Candidate | `summary-v1` at `e57b112` |
| Production (vN) | `summary-v1` at `d82f919` |
| Served model | `cyankiwi/Qwen3.8-Flash-Next-AWQ-INT4` |
| Dataset | `v1` |
| Seed | not set |
| Workflow run | [link](https://github.com/arnaud-maillard1/mlops-project/actions/runs/48407992077) |
