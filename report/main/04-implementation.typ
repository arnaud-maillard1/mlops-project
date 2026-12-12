#import "../metadata.typ": *

= Implementation <chap-implementation>

// Budget : environ 2 pages, une section par tâche.

== Tracing <sec-tracing>

// Tâche 1. Langfuse et callback LiteLLM, requêtes de synthèse tracées avec la version de
// configuration, latence p50 et p95
// avec 4 utilisateurs simulés.
Building on the existing local LLM service, we implemented a request tracing mechanism based on Langfuse. Tracing is performed via a `langfuse_otel` callback integrated into LiteLLM, which allows Langfuse to collect information in OpenTelemetry format. The vendor provides an easily configurable `docker compose` file @langfuse-docker-compose to run the various services required for tracing:

- *Langfuse* to visualize traces, metrics and annotate requests (web UI + REST API)
- *PostgreSQL* to store Langfuse data (users, projects, traces, annotations)
- *MinIO* for file or large prompt storage (not used in this project)
- *Redis* for caching
- *ClickHouse* for analytical trace storage (latency, request counts, etc.)

The callback activation is optional and only enabled when the `compose.tracing.yaml` file from the `infra/mlops` folder is used. In this project, Langfuse traces the following data:

- *P50 and P95 latency* of summarization requests with 4 simulated users
- *Request content*: summarization prompts and generated summaries (including system prompts not displayed to the user)
- *Trace ID* of each request to link them to the annotated dataset and judge evaluation
- Optional *tags* added to requests to identify those dedicated to judge/human evaluation or latency testing
#figure(
  drawio("./resources/img/tracing-architecture.drawio.svg", width: 70%),
  caption: [Tracing architecture. LiteLLM forwards telemetry to Langfuse via OTEL callback.],
) <fig-tracing-arch>

== Dataset <sec-dataset>

// Tâche 3. Choix des critères binaires, requêtes de synthèse sur des articles publics,
// sélection et annotation dans Langfuse, export figé des versions train et val.

== Evaluation <sec-evaluation>

// Tâche 4. Pour une configuration et un dataset : génération, jugement, contrôle de format,
// métriques d'une version. Validation du juge contre les annotations humaines.

On utilsie DVC pour pouvoir rerun uniquement ce qui est nécessaire et tous les résultats intermédiares, comme les summaries générés, le verdicts du juge, les metriques. Ensuite, la CI reprend ces résultats intermédiaires et métriques et les compare et fournit finalement un résultats qu'elle donne sous forme de de mardkwon en commataire de la PR.

#figure(
  drawio("./resources/img/eval-pipeline.drawio.svg", width: 70%),
  caption: [Evaluation pipeline. Its stages are declared in DVC, which reruns only those whose inputs changed.],
) <fig-eval-pipeline>

#figure(
  table(
    columns: (auto, 1fr, 1fr, 1fr, 1fr),
    align: (left, center, center, center, center),
    table.header([*Change in the PR*], [*Validate the judge*], [*Generate*], [*Judge + score*], [*Compare with vN*]),
    [`generation` only], [reused], [✓], [✓], [✓],
    [`judge`], [✓], [reused], [✓], [new baseline],
    [`dataset`], [✓], [✓], [✓], [new baseline],
    [Evaluation code], table.cell(colspan: 3)[stages whose code changed], [new baseline],
    [`generation` + other], table.cell(colspan: 4)[refused: the PR must be split],
  ),
  caption: [Stages run depending on what a pull request changes.],
) <tab-what-runs>

=== Métriques utilisées


== Continuous integration <sec-ci>

// Tâche 2. Décider quoi évaluer à partir des changements de params.yaml, réutiliser les
// résultats de vN dans des conditions identiques, stockage versionné des évaluations,
// test de significativité apparié, runner sur les PR et à la demande, rapport dans la PR.

#figure(
  drawio("./resources/img/ci-workflow.drawio.svg", width: 100%),
  caption: [CI workflow run on every pull request to `main`.],
) <fig-ci-workflow>
