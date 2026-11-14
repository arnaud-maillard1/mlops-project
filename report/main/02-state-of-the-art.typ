#import "../metadata.typ": *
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
  image("../resources/img/judge-workflow.svg", width: 100%),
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

== Evaluating a judge (meta-evaluation) <sec-judge-eval>
When it commes to evaluate the evaluator, the hard task begins: how to properly measure the ability of a LLM to judge reponses ?
In the early stages, one main domain was evaluated: the accordance of the answer with the one human would have provide @zheng2023judging. Nowadays, many research papers are raising some limits of this approach by highlighting four main stages when it comes to evaluates LLM judges. The following sections will explain them.
=== The closeness to human evaluation
This has been the main metric since 2023 and the first papers on the topic. A recent study shows that when we evaluate simply the LLM on the accordance of the answer with the one human would have provide, it overestimates the real capacity to discriminate between answers since it does not take the randomness into account. An approach to mitigate this issue is to use the kappa of Cohen, which is a statistical measure of the inter-rater relibility @norman2026reliability. Behind this hard term, the kappa of Cohen is a metric that measures the agreement between two entities rating the same thing while taking into account the fact that some matches could happen by chance:

$ kappa = (p_o - p_e) / (1 - p_e) $

where $p_o$ is the observed agreement and $p_e$ is the expected agreement by chance.

An audit has raised the question "what is the best answer" when evaluating an LLM judge. The results show that expert anotators and grand public anotators have a divergence of 23.6% regarding the opinion on the correctness of an answer @jha2026whose. This shows that the evaluation of a judge is not triavial since humans themselves do not agree on the correctness of an answer.

=== Accuracy
Researchers have found that when it comes to evaluate complexe tasks in coding, math or reasoning, LLMs tend to imitate the average human behaviour in this situation: voting for the most convaining answer. The JudgeBench benchmark shows that LLMs like GPT-4o or similar models are performing just better than randomness @tan2025judgebench.

A major issue is also that a correlation has been found between the ability to answer a question and the ability to judge the answer. This means that strong LLMs are more likely to be good judges@krumdick2025nofreelabels.
=== Reliability
The quality of an LLMs judges choice is not relevant for a model changing his output throughout different runs @norman2026reliability. In other words, a model might be consistent in its judgments, but still have strong biases. As the other metrics, the reliability itself is not enough to evaluate the quality of a judge. An prepublished paper shows that having the same semantical answer but different wording can lead to different judgments in 1 out of 4 cases @yagubyan2026coinflip.
=== Bias
It is interesting and important to be able to measure bias of LLMs judges. The CALM framework which stands for "Comprehensive Assessment of Language Model Judge Bias" has been proposed to measure 12 key potential biases of LLMs judges @ye2024calm:

#figure(
  table(
    columns: 2,
    align: (left, left),
    table.header([*Bias*], [*Description*]),
    [Position], [Favors answers at certain positions],
    [Verbosity], [Prefers longer responses over concise ones],
    [Compassion-Fade], [Different behavior for known vs. anonymized models],
    [Bandwagon], [Follows majority beliefs regardless of correctness],
    [Distraction], [Attends to irrelevant details],
    [Fallacy-Oversight], [Ignores logical errors, focuses on final results],
    [Authority], [Gives credibility to authority figures over evidence],
    [Sentiment], [Preference for positive or negative emotional content],
    [Diversity], [Bias toward certain demographic groups],
    [Chain-of-Thought], [Results vary with or without CoT prompting],
    [Self-Enhancement], [Favors answers generated by itself],
    [Refinement-Aware], [Scores differ when told an answer was refined],
  ),
  caption: [The 12 biases measured by the CALM framework. Adapted from @ye2024calm.],
) <tab-calm-biases>

=== Robustness to adversarial attacks
It is important to note that some LLMs are more robust to adversarial attacks than others. The paper "One token to Fool LLM-as-a-Judge" handles this topic and shows that a single token can be enough to fool a judge and make it choose the wrong answer. Some ansers containing ponctuation only like ":" or generic reasoning openers like "Let's solve this problem step by step" can lead to wrong evaluations @zhao2025onetoken.
