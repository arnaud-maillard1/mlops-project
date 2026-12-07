## Evaluation of `summary-v1`

**Change:** `generation`, so comparison with the production version.

> [!WARNING]
> Fake dataset (3 validation cases): these results only check the CI plumbing.

### Pass rate

| | Production (`summary-v1`) | Candidate (`summary-v1`) | Difference | p-value |
|---|---|---|---|---|
| **All criteria** | 100 % | 100 % | +0 pts (+0 / -0) | 1.000 |
| `fidelity` | 100 % | 100 % | +0 pts (+0 / -0) | 1.000 |
| `coverage` | 100 % | 100 % | +0 pts (+0 / -0) | 1.000 |

3 paired cases, McNemar exact, two-sided: +gained / -lost are the cases that pass only with the candidate / only with the production version.

### Judge validation (`judge-v1`, kappa ≥ 0.6)

| Criterion | Cohen's kappa | 95 % CI | Agreement |
|---|---|---|---|
| `fidelity` | 1.00 | [1.00, 1.00] | 100 % |
| `coverage` | 1.00 | [1.00, 1.00] | 100 % |

### Run

| | |
|---|---|
| Candidate | `summary-v1` at `46eb6dc` |
| Production (vN) | `summary-v1` at `71ef2f8` |
| Served model | `cyankiwi/Qwen3.8-Flash-Next-AWQ-INT4` |
| Dataset | `fake` |
| Seed | not set |
| Workflow run | [link](https://github.com/arnaud-maillard1/mlops-project/actions/runs/47853691967) |
