#import "../metadata.typ": *
#pagebreak()

= Implementation <chap-implementation>

// Budget : environ 2 pages, une section par tâche.

== Tracing <sec-tracing>

// Tâche 1. Langfuse et callback LiteLLM, requêtes de synthèse tracées avec la version de
// configuration, pouces et commentaires enregistrés comme scores, latence p50 et p95
// avec 4 utilisateurs simulés.

== Dataset <sec-dataset>

// Tâche 3. Choix des critères binaires, requêtes de synthèse sur des articles publics,
// sélection et annotation dans Langfuse, export figé des versions train et val.

== Evaluation <sec-evaluation>

// Tâche 4. Pour une configuration et un dataset : génération, jugement, contrôle de format,
// métriques d'une version. Validation du juge contre les annotations humaines.

== Continuous integration <sec-ci>

// Tâche 2. Décider quoi évaluer à partir des changements de params.yaml, réutiliser les
// résultats de vN dans des conditions identiques, stockage versionné des évaluations,
// test de significativité apparié, runner sur les PR et à la demande, rapport dans la PR.
