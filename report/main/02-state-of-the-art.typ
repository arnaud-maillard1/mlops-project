#import "/metadata.typ": *
#pagebreak()

= LLM-as-a-Judge <chap-llm-judge>

// Budget : environ 1,5 page pour les 6 sections.
// Rédiger en anglais, avec les termes utilisés dans les articles.

== Motivation <sec-why-judge>

// Arnaud.

Initially, chat assistants based on large language models (LLMs) are aligned with human preferences, and users strongly prefer them over the base models they come from. Classical benchmarks such as MMLU and HELM nevertheless fail to capture this difference, because they measure core capabilities, such as answering multiple-choice questions, rather than alignment with human preferences on open-ended tasks @zheng2023judging.

The paper that first studied LLM-as-a-judge systematically starts by proposing two benchmarks based on human votes @zheng2023judging. MT-Bench asks open-ended questions over multiple dialogue turns. Chatbot Arena hosts anonymous battles between two assistants, where the user votes for the response they prefer.

Human evaluation, however, remains slow and expensive @zheng2023judging. Automatic metrics such as BLEU and ROUGE (techniques that compare a generated text with a reference text based on the words they share) scale well, but fail to capture deeper nuances. LLM-as-a-judge delegates the evaluation to another LLM to combine the strengths of both approaches @gu2024survey. Strong LLM judges can match human preferences well. LLM-as-a-judge is also scalable, since it reduces human involvement, and explainable, since the judge provides an explanation with its score @zheng2023judging. Its reliability, however, remains a major challenge (see @sec-strengths-limits).

== Basic workflow <sec-judge-workflow>

// Arnaud.

An LLM judge is an LLM that evaluates an output against predefined criteria @gu2024survey. @fig-judge-workflow summarizes how it works, described below from left to right.

#figure(
  image("/resources/img/judge-workflow.svg", width: 100%),
  caption: [Basic LLM-as-a-judge workflow. Adapted from @wikimedia-judge-workflow.],
) <fig-judge-workflow>

The judge receives the question asked to the evaluated model and one or more candidate responses. Depending on their number, we distinguish @zheng2023judging @li2024generation:
- _point-wise_ judgment, with a single response, which the judge scores: it is less able to discern subtle differences between close responses;
- _pair-wise_ judgment, with two responses, which the judge compares: it scales poorly, since the number of pairs grows quadratically with the number of compared models;
- _list-wise_ judgment, with more than two responses, which the judge compares together.

These elements are inserted into the judge's prompt, together with a reference answer when one exists @li2024generation. The prompt also describes the task, the evaluation criteria (see @sec-criteria) and the expected form of the verdict, and it may contain already-judged examples. The judge can be a general-purpose LLM or a model fine-tuned specifically for judging @gu2024survey. The verdict can be @gu2024survey @li2024generation:
- a score, on a discrete scale (from 1 to 3, from 1 to 5 or from 1 to 10) or a continuous one (from 0 to 1 or from 0 to 100), which is the most widely used form;
- a Yes/No answer to a statement;
- the selection of the best response, between two responses or among several, for example to make a decision or filter content;
- a ranking of the responses.

The judge can also justify its verdict @zheng2023judging.

== Evaluation criteria <sec-criteria>

// David. Critères généraux utilisés par les juges : familles de critères (utilité,
// pertinence, exactitude, fidélité, sûreté, qualité globale...), comment les formuler
// (définition dans le prompt, grille, checklist de questions Oui/Non).
// Sources lues : From Generation to Judgment (section 3), G-Eval, CheckEval.

== Strengths and limits <sec-strengths-limits>

// David. Biais du juge (position, longueur, auto-préférence), limites en raisonnement
// et mesures pour les réduire (inverser l'ordre des réponses, etc.).
// Sources lues : Judging LLM-as-a-Judge (sections 3.3 et 3.4), A Survey on LLM-as-a-Judge (section 4.2).

== Evaluating a judge <sec-judge-eval>

// Robin. Accord du juge avec les humains (plus de 80 %, même niveau que l'accord entre
// humains), métriques d'accord (pourcentage, kappa), validation sur ses propres annotations.
// Sources lues : Judging LLM-as-a-Judge (section 4), A Survey on LLM-as-a-Judge (section 4.1),
// Who Validates the Validators?

== What's next <sec-whats-next>

// Robin. Pistes récentes : juges qui raisonnent, juges entraînés, Agent-as-a-Judge.
