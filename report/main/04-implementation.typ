#import "../metadata.typ": *

= Implementation <chap-implementation>

// Budget : environ 2 pages, une section par tâche.

== Tracing <sec-tracing>

// Tâche 1. Langfuse, ajouté au service par un override Docker, et callback LiteLLM,
// requêtes de synthèse tracées avec la version de
// configuration, latence p50 et p95
// avec 4 utilisateurs simulés.

== Dataset <sec-dataset>

// Tâche 3. Choix des critères binaires, requêtes de synthèse sur des articles publics,
// sélection et annotation dans Langfuse, export figé des versions train et val.

== Evaluation <sec-evaluation>

// Tâche 4. Pour une configuration et un dataset : génération, jugement, contrôle de format,
// métriques d'une version. Validation du juge contre les annotations humaines.
// Stages déclarés dans dvc.yaml, sorties dans out/ (versionnées dans Git).

We use DVC to rerun only the stages whose inputs changed, and to keep every intermediate result: the generated summaries, the judge's verdicts and the metrics. On every pull request, the CI then compares these results with those of the production version (vN) and posts the outcome as a Markdown comment (@sec-ci).

#figure(
  drawio("/resources/img/eval-pipeline.drawio.svg", width: 70%),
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

=== Métriques utilisées


== Continuous integration <sec-ci>

// Tâche 2. Décider quoi évaluer à partir des changements de params.yaml, réutiliser les
// résultats de vN dans des conditions identiques, stockage versionné des évaluations,
// test de significativité apparié, runner sur les PR et à la demande, rapport dans la PR.
// La CI (job classify) décide : comparaison avec vN, nouvelle baseline ou PR refusée ;
// DVC décide seulement quels stages relancer.

The CI then runs the comparison with vN (@fig-eval-pipeline, bottom frame).

#figure(
  drawio("/resources/img/ci-workflow.drawio.svg", width: 100%),
  caption: [CI workflow run on every pull request to `main`.],
) <fig-ci-workflow>
