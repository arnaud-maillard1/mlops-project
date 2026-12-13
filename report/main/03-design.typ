#import "../metadata.typ": *

= Design <chap-design>

// Budget : environ 1,5 page.

This chapter describes the improvement loop of the LLM configuration for our use case, document summarisation, then the architecture that supports it, and finally the main design choices.

== Improvement loop <sec-improvement-loop>

// Les 8 étapes de la boucle : production, collecte, annotation, dataset,
// validation du juge, amélioration, évaluation, décision. Au centre, la boucle de chaque
// PR (même dataset, même juge) ; sur le côté, les étapes d'une nouvelle version du dataset.
// L'amélioration d'une PR change le prompt ou les paramètres de génération : c'est le seul
// cas comparé à vN.

The goal is to improve the configuration of the LLM continuously, on evidence rather than intuition. @fig-improvement-loop shows the 2 loops that serve this goal.

#figure(
  drawio("./resources/img/improvement-loop.drawio.svg", width: 100%),
  caption: [Improvement loop. The cycle in the centre runs for each pull request; the steps on the right only for a new dataset version.],
) <fig-improvement-loop>

The main loop runs for each pull request. A pull request changes the system prompt or the generation parameters (vN+1), the judge grades the answers of vN and vN+1 on the same cases, and a human merges the pull request only if vN+1 is significantly better. Dataset, judge and model stay the same, so a difference can only come from the candidate. Putting a configuration in production thus remains a human decision, made by merging the pull request.

The occasional loop builds the dataset, first at its creation, then each time it grows. Summarisation requests are selected among the traces of the service. The team annotates each selected case with a true or false label per criterion and with the key points the summary is expected to contain. The annotated cases are then exported as a frozen version of the dataset, split into a train and a validation set. Each case holds the request, the document, the answer of the model, its human labels and the expected key points. The judge is adjusted on the train set and validated against the human labels of the validation set (@sec-judge-eval), and it is only used if it agrees with them. This loop produces a new baseline, without comparison.

== Architecture <sec-architecture>

// Ce que la pile MLOps (Langfuse, pipeline d'évaluation, CI) ajoute au service LLM de
// l'équipe, où chaque composant tourne et pourquoi ; le service reste seul après le projet.
// Pas de configuration ici (→ chapitre 4).

@fig-architecture shows the 2 blocks of the system. The LLM service (Open WebUI, LiteLLM, vLLM, the model and its GPUs) and the MLOps stack were both set up during this project, but they are kept apart, because the team wants to keep the local LLM after the project, whereas the MLOps stack will be kept or not depending on its results.

#figure(
  drawio("./resources/img/mlops.drawio.svg", width: 100%),
  caption: [Architecture: the MLOps stack added to the LLM service.],
) <fig-architecture>

LiteLLM is the single entry point to the model. Every request goes through it, whether it comes from Open WebUI or from the API, and is traced to Langfuse without changing Open WebUI. The judge and the candidate also call the model through this entry point, so they use the same LiteLLM, vLLM and model as the users. They only skip Open WebUI, which is why the evaluation sends the system prompt and the generation parameters itself, as Open WebUI does for the users.

Langfuse holds both the traces and the annotation queue, so the cases are annotated where they were collected. Langfuse keeps changing, however, while an evaluation must be reproducible. The dataset is therefore frozen outside Langfuse when it is exported.

The model, Langfuse and the evaluation runs stay on the team's GPU server, while the dataset and the results are stored in Git (@sec-design-choices).


== Main design choices <sec-design-choices>

// Choix principaux et leur justification, avec des renvois au @chap-llm-judge[Chapitre] :
// critères binaires, façon de juger les réponses de vN et vN+1 (à confirmer),
// test de significativité apparié, séparation entre le calcul (eval/) et l'orchestration (CI),
// DVC pour ne relancer que ce qui a changé.

In addition to the loop and the architecture above, a few specific design choices were made.

- *Human key points.* Coverage is judged against key points written by the annotator, not against what the judge considers important.
- *Paired comparison.* Each answer is graded alone, and vN and vN+1 are then compared case by case with a paired significance test, since both answer the same cases.
- *Stable split per document.* The split depends only on a hash of the document, so a case never moves between the train and the validation set from one dataset version to the next.
- *Everything in Git.* The dataset and all the results take about 1 MB of text, so they are committed with the code, with no database or DVC remote to set up. Everyone can read every case, nothing is lost when the server is shut down, and the documents are open-access papers that can leave the server.

The project relies on 2 simplifications to stay within its time frame.

- *Same model for the judge.* The server serves a single model at a time, so the judge is the evaluated model itself, which exposes the evaluation to self-enhancement bias (@tab-calm-biases).
- *Text instead of PDF.* The model always receives the document as text, never as a PDF, which keeps each case easy to version and export.
