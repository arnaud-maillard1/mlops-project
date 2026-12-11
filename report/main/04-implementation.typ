#import "../metadata.typ": *

= Implementation <chap-implementation>

// Budget : environ 2 pages, une section par tâche.

== Tracing <sec-tracing>

// Tâche 1. Langfuse et callback LiteLLM, requêtes de synthèse tracées avec la version de
// configuration, latence p50 et p95
// avec 4 utilisateurs simulés.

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
