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

// Hugo. Objectif global et tableau SMART O1 à O4 : traçabilité, dataset annoté,
// évaluation fiable, comparaison automatisée. Source : docs/projet-mlops.md, section 6
// (les dates sont encore à compléter). Le chapitre des résultats (@chap-results) reprend
// les mêmes objectifs un par un.

== Scope <sec-scope>

// Périmètre : un seul use case (synthèse d'articles scientifiques), critères binaires
// OUI/NON, ce qui est hors périmètre.

== Report structure <sec-report-structure>

// Plan du rapport en quelques phrases, avec des renvois du type @chap-llm-judge[Chapitre].
