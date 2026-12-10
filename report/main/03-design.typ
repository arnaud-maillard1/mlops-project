#import "../metadata.typ": *

= Design <chap-design>

// Budget : environ 1,5 page.

Here is the overview diagram :

#figure(
  drawio("/resources/img/mlops.drawio.svg", width: 100%),
  caption: [Architecture: the MLOps stack added to the LLM service.],
) <fig-architecture>

== Improvement loop <sec-improvement-loop>

// Hugo et tous. Les 8 étapes de la boucle : production, collecte, annotation, dataset,
// validation du juge, amélioration, évaluation, décision. Au centre, la boucle de chaque
// PR (même dataset, même juge) ; sur le côté, les étapes d'une nouvelle version du dataset.

#figure(
  drawio("/resources/img/improvement-loop.drawio.svg", width: 100%),
  caption: [Improvement loop. The cycle in the centre runs for each pull request; the steps on the right only for a new dataset version.],
) <fig-improvement-loop>

== Architecture <sec-architecture>

// Comment la pile MLOps (Langfuse, LiteLLM, runner CI auto-hébergé) s'ajoute au service
// LLM existant, et comment les composants interagissent.



== Main design choices <sec-design-choices>

// Choix principaux et leur justification, avec des renvois au @chap-llm-judge[Chapitre] :
// critères binaires, façon de juger les réponses de vN et vN+1 (à confirmer),
// test de significativité apparié, séparation entre le calcul (eval/) et l'orchestration (CI).

Choix :
- tout stocker dans Git parce que :
  - c'est plus simple : il n'y a rien à configurer ni d'accès à donner ;
  - tout le monde voit le détail de chaque cas, y compris les membres extérieurs ;
  - rien ne se perd quand meduse s'éteint ou disparaît après le master.
  - Autre ?
Simplifications utilisées afin de garder un projet simple, mais qui ont un impact (on en est conscient):
- le LLM juge et le LLM évalué sont les mêmes
- le LLM juge retourne ses critères en JSON et ceci est fait en espérant qu'il retourne un JSON valide. Il faudrait forcer un JSON valide côté VLLM avec response_format
- Autre ?
