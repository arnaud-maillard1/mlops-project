# MLOps project - Continuous evaluation of a local LLM with LLM-as-a-judge

This repository adds an MLOps layer to the local LLM we are setting up for Hugo and Arnaud's team, to evaluate and improve its answers continuously. Requests are traced in Langfuse, and a sample of them feeds a dataset annotated by the team. An LLM judge, validated against human labels, compares each new configuration (system prompt, parameters) with the one in production. The evaluation and comparison are automated in a CI pipeline, executed by a runner hosted on the server.

## Improvement loop

1. **Production**: users send requests, and the LLM answers with the current configuration (vN).
2. **Collection**: the trace (input, answer, configuration version) is stored in Langfuse. A sample of summary traces is selected regularly.
3. **Annotation**: the developers annotate the selected cases in Langfuse against criteria defined for a specific use case (e.g. use case: summarizing a scientific paper; criteria: coverage, fidelity). Each criterion is answered with YES or NO. All the annotated cases now form a dataset.
4. **Dataset**: the dataset is exported as a frozen, versioned file and split into a train set and a validation set.
5. **Judge validation**: the developers tune the judge prompt on the annotated cases of the train set, then its agreement with the human labels is measured on the validation set.
6. **Improvement**: based on the errors in the train set, a new configuration (vN+1: system prompt and other parameters written in `params.yaml`) is written by hand or generated with DSPy.
7. **Evaluation (main use of the LLM judge)**: vN and vN+1 answer the validation set, and the judge validated in step 5 grades the answers of both versions.
8. **Decision**: vN+1 goes to production, through a manual step (merging the PR), only if it performs better with a significant difference. The loop then starts again from production.

## Infrastructure

The diagram below summarizes how the MLOps stack integrates with the LLM service: it shows all the technologies involved and how they interact.

![Infrastructure](report/resources/img/mlops.drawio.svg)

## Repository structure

```
mlops-llm/
├── infra/
│   ├── service/                # copy of the team's LLM service, never edited
│   │   └── UPSTREAM_COMMIT     # commit of the team repo the copy comes from
│   ├── service-local/          # local dev config (Ollama, no GPU required)
│   │   ├── compose.yaml        # override for local dev
│   │   ├── litellm/
│   │   └── secrets/
│   └── mlops/                  # MLOps stack added next to the service
│       ├── compose.langfuse.yaml
│       ├── runner/
│       └── ...
├── params.yaml                 # configuration in production
├── dvc.yaml                    # stages of the evaluation pipeline (DVC)
├── eval/                       # evaluation pipeline, run manually or by the CI runner
├── .github/workflows/          # CI: evaluation and report
├── docs/                       # project documentation
│ └── ci-cd.md                  # CI/CD design: evaluation runs, results storage
├── datasets/                   # frozen dataset versions exported from Langfuse
├── results/                    # summary of each evaluation, one folder per PR
└── report/                     # Typst report
    └── resources/img/          # diagrams, shared with the docs
```

- **`infra/service/`**: copy of Hugo and Arnaud's team's LLM service (vLLM, LiteLLM, Caddy), without secrets. It is never edited directly, only replaced by a new copy of the team's repository, and `UPSTREAM_COMMIT` records the copied version.
- **`infra/service-local/`**: local development configuration using Ollama instead of vLLM (no NVIDIA GPU required). See [Local Development](#local-development) below.
- **`infra/mlops/`**: everything the project adds to the service and `runner/` contains the setup of the self-hosted CI runner.
- **`params.yaml`**: the configuration in production (model, system prompt, generation parameters, judge, dataset version). Every improvement proposal is a change to this file, evaluated before it can go to production.
- **`eval/`**: `dataset/` exports the annotated cases from Langfuse into frozen dataset versions, and `pipeline/` compares the production version with the candidate version and validates the judge against human annotations. The pipeline can be run manually or by the CI runner. Its stages are declared in `dvc.yaml`, so DVC only reruns the stages whose inputs changed.
- **`.github/workflows/`**: CI workflows that run the evaluation pipeline on the server for each PR changing the configuration, and publish its report in the PR. Putting a configuration in production remains a manual step: merging the PR. See [`docs/ci-cd.md`](docs/ci-cd.md).
- **`results/`**: summary of each evaluation (metrics, report, versions used), committed by the CI runner to the PR branch, in `results/pr<N>_<version>/`. It reaches `main` with the configuration when the PR is merged. The per-case answers and verdicts are committed in `out/`, next to `dvc.lock`.
- **`docs/`**: project documentation (topic, design, setup and usage). The diagrams are in `report/resources/img/`, shared with the report (Typst only reads files inside `report/`); they are `.drawio.svg` files, editable in draw.io.
- **`report/`**: the course report, written in Typst.

## Local Development

Two backends are supported:
- **Ollama** : Apple Silicon or Linux without NVIDIA GPU
- **CUDA** : Linux with NVIDIA GPU (faster for evaluations)

### 1. Start Langfuse

```bash
cd infra/mlops
docker compose -f compose.langfuse.yaml up -d
# Wait ~30s, then open http://localhost:3001
# Create an account, a project, and get API keys (Settings → API Keys)
```

### 2. Configure secrets

```bash
cd ../service-local
cp secrets/litellm.env.example secrets/litellm.env
cp secrets/postgres.env.example secrets/postgres.env
cp secrets/open-webui.env.example secrets/open-webui.env
# Edit secrets/litellm.env with your Langfuse keys
```

### 3. Choose backend and start

**Option A: Ollama** (no GPU required)

```bash
# Install Ollama and pull model
ollama pull qwen2.5:7b

# Select Ollama config
cd litellm && ln -sf config.ollama.yaml config.yaml && cd ..

# Start services
docker compose -f ../service/compose.yaml -f compose.ollama.yaml up -d
```

**Option B: CUDA** (NVIDIA GPU)

```bash
# Select CUDA config
cd litellm && ln -sf config.cuda.yaml config.yaml && cd ..

# Start services
docker compose -f ../service/compose.yaml -f compose.cuda.yaml up -d
```

### Services

| Service | URL |
|---------|-----|
| Open WebUI | http://localhost:3000 |
| LiteLLM API | http://localhost:4000 |
| Langfuse | http://localhost:3001 |

**Verify tracing:** After a chat in Open WebUI, traces appear in Langfuse → Traces.
