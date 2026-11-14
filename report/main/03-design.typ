#import "../metadata.typ": *
#pagebreak()

= Design <chap-design>

// Budget : environ 1,5 page.

== Improvement loop <sec-improvement-loop>

// Hugo et tous. Les 8 étapes de la boucle : production, collecte, annotation, dataset,
// validation du juge, amélioration, évaluation, décision. Schéma de Hugo
// (docs/assets/mlops.drawio.png), à reprendre ou à simplifier.

== Architecture <sec-architecture>

// Comment la pile MLOps (Langfuse, LiteLLM, runner CI auto-hébergé) s'ajoute au service
// LLM existant, et comment les composants interagissent.

== Main design choices <sec-design-choices>

// Choix principaux et leur justification, avec des renvois au @chap-llm-judge[Chapitre] :
// critères binaires, façon de juger les réponses de vN et vN+1 (à confirmer),
// test de significativité apparié, séparation entre le calcul (eval/) et l'orchestration (CI).
