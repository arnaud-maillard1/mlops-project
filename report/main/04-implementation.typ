#import "../metadata.typ": *

= Implementation <chap-implementation>

// Budget : environ 2 pages, une section par tâche.

== Tracing <sec-tracing>

// Tâche 1. Langfuse, ajouté au service par un override Docker, et callback LiteLLM,
// requêtes de synthèse tracées avec la version de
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
// Stages déclarés dans dvc.yaml, sorties dans out/ (versionnées dans Git).

We use DVC to rerun only the stages whose inputs changed, and to keep every intermediate result: the generated summaries, the judge's verdicts and the metrics. On every pull request, the CI then compares these results with those of the production version (vN) and posts the outcome as a Markdown comment (@sec-ci).

#figure(
  drawio("./resources/img/eval-pipeline.drawio.svg", width: 70%),
  caption: [Evaluation pipeline. Its stages are declared in DVC, which reruns only those whose inputs changed.],
) <fig-eval-pipeline>

#figure(
  table(
    columns: (auto, 1fr, 1fr, 1fr),
    align: (left, center, center, center),
    table.header([*Change in the PR*], [*Validate the judge*], [*Generate*], [*Judge + score*]),
    [`generation`], [reused], [✓], [✓],
    [`judge`], [✓], [reused], [✓],
    [`dataset`], [✓], [✓], [✓],
    [Evaluation code], table.cell(colspan: 3)[stages whose code changed],
  ),
  caption: [Stages rerun by DVC depending on what a pull request changes.],
) <tab-dvc-reruns>

=== Metrics <sec-metrics>

The stages "Score" and "Validate the judge" of @fig-eval-pipeline compute 2 metrics.

- *Pass rate.* Share of the cases whose criteria the judge all marks as true, overall and per criterion. An unreadable verdict counts as a failure.
- *Cohen's kappa.* Agreement between the judge and the human labels per criterion, with its 95 % confidence interval (@sec-judge-eval). The judge is only used if it reaches 0.6 on each criterion that has at least 3 cases of each human value.

// A parler ?
// - JSON non forcé ?


== Continuous integration <sec-ci>

// Tâche 2. Décider quoi évaluer à partir des changements de params.yaml, réutiliser les
// résultats de vN dans des conditions identiques, stockage versionné des évaluations,
// test de significativité apparié, runner sur les PR et à la demande, rapport dans la PR.
// La CI (job classify) décide : comparaison avec vN, nouvelle baseline ou PR refusée ;
// DVC décide seulement quels stages relancer.

The CI then runs the comparison with vN (@fig-eval-pipeline, bottom frame). Both versions answer the same cases, so the comparison uses a paired test, McNemar's exact test @mcnemar1947note. It only counts the cases where the 2 versions disagree, and checks whether vN+1 wins them more often than chance would allow. The pass rate of each version, their difference and the p-value are reported overall and per criterion.

#figure(
  drawio("./resources/img/ci-workflow.drawio.svg", width: 100%),
  caption: [CI workflow run on every pull request to `main`.],
) <fig-ci-workflow>
