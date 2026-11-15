# MLOps project - Continuous evaluation of a local LLM with LLM-as-a-judge

This repository adds an MLOps layer to the local LLM we are setting up for Hugo and Arnaud's team, to evaluate and improve its answers continuously. Requests are traced in Langfuse, and a selection of them (problematic, well-rated and ordinary cases) feeds an annotated dataset. An LLM judge, validated against human labels, compares each new configuration (system prompt, parameters) with the one in production. The evaluation and comparison are automated in a CI pipeline, executed by a runner hosted on the server.

## Improvement loop

1. **Production**: users send requests, the LLM answers with the current configuration (vN), and users can rate each answer (thumbs up or down) with a short comment.
2. **Collection**: the trace (input, answer, configuration version) and the rating are stored in Langfuse. A selection of traces is made regularly: thumbs down, thumbs up and a sample of unrated ones.
3. **Annotation**: the developers annotate the selected cases in Langfuse against criteria defined for a specific use case (e.g. use case: summarizing a scientific paper; criteria: coverage, fidelity). Each criterion is answered with YES or NO. All the annotated cases now form a dataset.
4. **Dataset**: the dataset is exported as a frozen, versioned file and split into a train set and a validation set.
5. **Judge validation**: the developers tune the judge prompt on the annotated cases of the train set, then its agreement with the human labels is measured on the validation set.
6. **Improvement**: based on the errors in the train set, a new configuration (vN+1: system prompt and other parameters written in `params.yaml`) is written by hand or generated with DSPy.
7. **Evaluation (main use of the LLM judge)**: vN and vN+1 answer the validation set, and the judge validated in step 5 grades the answers of both versions.
8. **Decision**: vN+1 goes to production, through a manual step, only if it performs better with a significant difference. The loop then starts again from production.

## Infrastructure

The diagram below summarizes how the MLOps stack integrates with the LLM service: it shows all the technologies involved and how they interact.

![Infrastructure](docs/assets/mlops.drawio.png)

## Repository structure

```
mlops-llm/
├── infra/
│   ├── service/                # copy of the team's LLM service, never edited
│   │   └── UPSTREAM_COMMIT     # commit of the team repo the copy comes from
│   └── mlops/                  # MLOps stack added next to the service
│       ├── compose.mlops.yaml
│       ├── litellm/
│       ├── langfuse/
│       ├── runner/
│       ├── mlops.sh
│       └── .env.mlops.example
├── params.yaml                 # configuration in production
├── eval/                       # evaluation pipeline, run manually or by the CI runner
├── .github/workflows/          # CI: evaluation and report
├── docs/                       # project documentation
│ └── assets/                   # diagrams and images
├── datasets/                   # frozen dataset versions exported from Langfuse
└── report/                     # Typst report
```

- **`infra/service/`**: copy of Hugo and Arnaud's team's LLM service (vLLM, LiteLLM, Caddy), without secrets. It is never edited directly, only replaced by a new copy of the team's repository, and `UPSTREAM_COMMIT` records the copied version.
- **`infra/mlops/`**: everything the project adds to the service and `runner/` contains the setup of the self-hosted CI runner.
- **`params.yaml`**: the configuration in production (model, system prompt, generation parameters, judge, dataset version). Every improvement proposal is a change to this file, evaluated before it can go to production.
- **`eval/`**: the pipeline that compares the production version with the candidate version and validates the judge against human annotations. It can be run manually or by the CI runner.
- **`.github/workflows/`**: CI workflows that run the evaluation pipeline on the server when requested and publish its report. Putting a configuration in production remains a manual step.
- **`docs/`**: project documentation (topic, design, setup and usage), with diagrams and images in `docs/assets/`.
- **`report/`**: the course report, written in Typst.
