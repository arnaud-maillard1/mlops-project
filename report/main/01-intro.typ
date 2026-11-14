#import "../metadata.typ": *

#if display.titlepage or tableof.toc or tableof.tot or tableof.tol or tableof.toe or tableof.tof {
  pagebreak()
}

= Introduction <chap-intro>

// Budget : environ 1 page pour tout le chapitre.
// Contexte : le service LLM local de l'équipe (vLLM, LiteLLM, Open WebUI) et son usage pour
// la synthèse d'articles scientifiques. Problème : rien ne permet de savoir si une nouvelle
// configuration (prompt système, paramètres) est meilleure que celle en production.

== Objectives <sec-objectives>

// Hugo. Objectif global et tableau SMART O1 à O4 : traçabilité, reproductibilité,
// évaluation fiable, comparaison automatisée. Source : docs/projet-mlops.md, section 6
// (les dates sont encore à compléter). Le chapitre des résultats (@chap-results) reprend
// les mêmes objectifs un par un.

== Scope <sec-scope>

// Périmètre : un seul use case (synthèse d'articles scientifiques), critères binaires
// OUI/NON, ce qui est hors périmètre.

== Report structure <sec-report-structure>

// Plan du rapport en quelques phrases, avec des renvois du type @chap-llm-judge[Chapitre].
