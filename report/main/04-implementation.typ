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

// Tâche 3. Critères binaires et leur définition, requêtes de synthèse sur des articles publics,
// sélection et annotation dans Langfuse, cas exclus à l'export et meta.json, choix de la
// version à la main dans params.yaml. Déjà dit : export figé et contenu d'un cas (3.1), split (3.3).

The use case is document summarisation: open-access technical documents (scientific articles, research briefs, datasheets, policy reports) summarised in a few sentences. The dataset is built from traces of real summarisation requests, annotated in Langfuse, then frozen as a versioned export.

=== Documents and requests

We selected 30 open-access documents, with varied topics and lengths. They were originally PDFs, converted to plain text (`.txt`) so they could be sent to the model, which only ever receives text (@sec-design-choices). They were then sent to the model by `eval/dataset/send_requests.py`, which calls LiteLLM with the `generation` settings of `params.yaml` and without the `eval` tag: the traces appear in Langfuse exactly like user traffic, so they can be annotated like any other request. Three different requests were used, to obtain summaries of varied lengths: "Summarize this document in a few sentences." (all 29 cases of v1, 29 of the 45 cases of v2), "Write a detailed summary of this document in 150 to 250 words." and "Summarize this document and explain its context and implications." (8 cases each in v2).

=== Criteria and key points

Three binary, verifiable criteria were defined, as Langfuse score configurations (@sec-criteria discusses why binary criteria and how they are formulated in the judge's prompt):

- *Coverage*: the summary contains each key point expected from the document.
- *Fidelity*: every fact, number and conclusion of the summary appears in the document, without distortion.
- *Length*: the summary is between 150 and 250 words (the format criterion).

For each document, the annotator also writes the *key points* — the ideas a good summary must contain, e.g. the objective, the main result and the main limitation of the paper — before reading the model's answer (4 or 5 in most of our cases, between 2 and 7 overall). Coverage is judged against these key points (@sec-criteria, @sec-design-choices).

=== Annotation in Langfuse

The traces were added to an annotation queue ("MLOPS") in Langfuse. Each case was annotated by hand in the Langfuse UI: a true/false score per criterion, and the key points as a list in the comment of the coverage score. When several annotators scored the same case, the export keeps the oldest score per criterion, so the dataset labels always come from a single annotator.

To check that the labels are reliable, 15 cases were annotated independently by a second annotator: `scripts/make_2nd_annotation_file.py` produced a separate file (`annotations_2.jsonl`, with a `labels_2` field) that the second annotator filled in the same queue. Cohen's kappa between the two annotators is then computed per criterion by `scripts/compute_kappa.py` (@sec-results-o2).

=== Frozen export and split

`eval/dataset/export.py` reads the annotated queue through the Langfuse API and writes a frozen folder `datasets/<version>/`: a version is never overwritten, a new one gets a new name. Cases missing a label or key points are excluded and recorded with their reason in `meta.json`, together with the provenance, the split rule and the sha256 of `val.jsonl`. The train/validation split is stable: it depends only on the sha256 of the document text (30% in validation), so a document never changes side from one version to the next, and the judge is never validated on a document it was tuned on.

Two versions were exported: v1 (29 cases: 19 train, 10 validation) and v2 (45 cases: 29 train, 16 validation), each time with one trace excluded for a missing `length` label. Using a version is a separate, manual decision: its name and the val hash are copied into `params.yaml`, and the CI checks that hash before each run.

== Evaluation <sec-evaluation>

A configuration is a single file, `params.yaml`, with a section per concern. `generation` holds the settings sent with each request (system prompt, temperature, reasoning, maximum length), `judge` holds the prompt and settings of the judge, `dataset` names the frozen dataset version (@sec-dataset), and `model` names the served model. Each stage of @fig-eval-pipeline reads only the section written in its box.

#figure(
  drawio("./resources/img/eval-pipeline.drawio.svg", width: 70%),
  caption: [Evaluation pipeline. Its stages are declared in DVC, which reruns only those whose inputs changed.],
) <fig-eval-pipeline>

The pipeline only reads the validation set, and the arrows of @fig-eval-pipeline show which fields of a case each stage uses.

- *Generate* sends the request followed by the document, as a user does in the chat, with the system prompt and the parameters of `generation`.
- *Judge* grades each summary in a single call and answers in JSON with a boolean per criterion. For fidelity, it must quote the passage of the document behind each statement. For length, the code counts the words and gives the count to the judge, since an LLM counts words poorly.
- *Validate the judge* has the judge grade the annotated answers instead of the generated ones, and compares its verdicts with the human labels. It therefore does not depend on `generation`.

DVC hashes the inputs of each stage and reruns only the stages whose inputs changed (@tab-dvc-reruns). Every output is committed to Git in `out/` with `dvc.lock`, so each summary and verdict of each run stays readable. On every pull request, the CI then compares the verdicts with those of the production version (@sec-ci).

#figure(
  table(
    columns: (auto, 1fr, 1fr, 1fr),
    align: (left, center, center, center),
    table.header([*Change in the PR*], [*Validate the judge*], [*Generate*], [*Judge + score*]),
    [`generation`], [reused], [rerun], [rerun],
    [`judge`], [rerun], [reused], [rerun],
    [`dataset`], [rerun], [rerun], [rerun],
    [Evaluation code], table.cell(colspan: 3)[stages whose code changed],
  ),
  caption: [Stages rerun by DVC depending on what a pull request changes.],
) <tab-dvc-reruns>

=== Metrics <sec-metrics>

The stages "Score" and "Validate the judge" of @fig-eval-pipeline compute 3 metrics.

- *Pass rate.* Share of the cases whose criteria the judge all marks as true, overall and per criterion. An unreadable verdict counts as a failure, since vLLM does not enforce the JSON format.
- *Agreement.* Share of the cases where the judge and the human give the same label, per criterion ($p_o$ in the formula of @sec-judge-eval). It is reported next to Cohen's kappa, which corrects it for the agreement expected by chance.
- *Cohen's kappa.* Agreement between the judge and the human labels per criterion (@sec-judge-eval). The judge is only used if it reaches 0.6 on each criterion that has at least 3 cases of each human value. Kappa is reported with its 95 % confidence interval, computed as in @mchugh2012kappa
  $ kappa plus.minus 1.96 dot sqrt((p_o (1 - p_o)) / n) / (1 - p_e) $
  where $n$ is the number of cases and 1.96 is the value that covers 95 % of a normal distribution. The interval is clipped to $[-1, 1]$, the range of kappa.

== Continuous integration <sec-ci>

GitHub Actions checks what changed in each pull request (@fig-ci-workflow). A new system prompt or a change to the generation parameters triggers a comparison with the production version. Changes to the judge, dataset version or evaluation code require a new baseline. The workflow rejects pull requests that mix the two kinds of changes so we can measure the effect of the generation change alone.

The evaluation runs on a self-hosted runner on the GPU server, under a user without administrator rights. There is a single runner, so only one evaluation uses the GPUs at a time. Before running DVC, the runner checks that vLLM serves the model named in `params.yaml`. It also checks the hash of the validation set. The run stops before judging if the judge fails its validation (@sec-metrics).

The workflow compares each new result with the stored production result for the same case (@fig-eval-pipeline). McNemar's exact test @mcnemar1947note uses only cases where one version passes and the other fails. It tests whether gains and losses are equally likely.

The workflow posts a comment on the pull request and commits the results and `dvc.lock` to the branch. The folder `results/pr<N>_<version>/` holds the metrics and the report. It also holds a manifest that records the commits, the served model and the workflow run. Pull requests are squash-merged, so the configuration and the results that justify it land in the same commit on `main`. These results then become the baseline for future comparisons. The repository file `docs/ci-cd.md` gives the full details.

#figure(
  drawio("./resources/img/ci-workflow.drawio.svg", width: 100%),
  caption: [CI workflow run on every pull request to `main`.],
) <fig-ci-workflow>
