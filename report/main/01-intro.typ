#import "../metadata.typ": *

#if display.titlepage or tableof.toc or tableof.tot or tableof.tol or tableof.toe or tableof.tof {
  pagebreak()
}

= Introduction <chap-intro>
The usage of large language models is growing rapidly in many domains. However, due to their complexity and the lack of transparency, it is difficult to evaluate their performance and compare different configurations.\
In this project, we present a prototype of a continuous monitoring system for an already existing local LLM service. The goal is to be able to monitor different metrics of the LLM service starting from the prompt traces. The chosen use case, summarization of documents, serves as a proof of concept to evaluate different prompts and configurations of the LLM service. An LLM-as-a-judge is used to evaluate the quality of the generated summaries and compare them to a baseline. The evaluation is done in a continuous integration pipeline that runs on every pull request to the main branch of the project repository.

// Budget : environ 1 page pour tout le chapitre.
// Contexte : le service LLM local de l'équipe (vLLM, LiteLLM, Open WebUI) et son usage pour
// la synthèse d'articles scientifiques. Problème : rien ne permet de savoir si une nouvelle
// configuration (prompt système, paramètres) est meilleure que celle en production.

== Objectives <sec-objectives>

The main goal is to build a reliable LLM judge, validated on a team-annotated dataset, that automatically grades the local LLM's summaries and compares two versions of its configuration. This goal is broken down into four SMART objectives:

- *O1 – Traceability*: Trace every summary request with its configuration version using LiteLLM's built-in Langfuse callback. Target: 100% of requests traced, latency p50 and p95 measured with 4 simulated users.

- *O2 – Annotated dataset*: Build a frozen train/validation dataset from selected Langfuse traces using Langfuse's annotation queues. Target: at least 60 cases with inter-annotator agreement κ ≥ 0.7.

- *O3 – Reliable judge*: Develop a judge that agrees with human labels on fidelity, coverage, and format using binary, verifiable criteria. Target: Cohen's κ ≥ 0.6 on each criterion on held-out data.

- *O4 – Automated comparison*: Compare version N+1 with version N on the validation set under identical conditions using a self-hosted CI runner. Target: pass-rate gap and statistical significance reported.

== Scope <sec-scope>

In this project, we focus our attention on the summarization of documents using three criteria: fidelity, coverage and summary length. The evaluation is done using binary criteria (True/False).
The implementation is designed to easily adapt some basic parameters of the LLM service, such as the system prompt, the temperature and the maximum number of tokens for evaluation. However, the evaluation is not designed to compare different LLM services or to evaluate other use cases.

#pagebreak()
