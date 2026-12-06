## Evaluation of `summary-v1`

**Change:** `dataset`, so dataset checks and judge validation, then new baseline (no comparison).

> [!WARNING]
> Fake dataset (3 validation cases): these results only check the CI plumbing.

### Pass rate

| | `summary-v1` |
|---|---|
| **All criteria** | 100 % |
| `fidelity` | 100 % |
| `coverage` | 100 % |

3 cases. New baseline: later generation changes are compared with it.

### Judge validation (`judge-v1`, kappa ≥ 0.6)

| Criterion | Cohen's kappa | 95 % CI | Agreement |
|---|---|---|---|
| `fidelity` | 1.00 | [1.00, 1.00] | 100 % |
| `coverage` | 1.00 | [1.00, 1.00] | 100 % |

### Run

| | |
|---|---|
| Candidate | `summary-v1` at `dc4128b` |
| Production (vN) | `summary-v1` at `18d29fd` |
| Served model | `cyankiwi/Qwen3.8-Flash-Next-AWQ-INT4` |
| Dataset | `fake` |
| Seed | not set |
| Workflow run | [link](https://github.com/arnaud-maillard1/mlops-project/actions/runs/47697550590) |
