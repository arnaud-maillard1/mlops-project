#import "../metadata.typ": *
#pagebreak()
= #i18n("appendix-title", lang: option.lang) <sec:appendix>
#set heading(numbering: "A.1")

== Tracing architecture <app-tracing>

#figure(
  drawio("./resources/img/tracing-architecture.drawio.svg", width: 70%),
  caption: [Tracing architecture. LiteLLM forwards telemetry to Langfuse via OTEL callback.],
) <fig-tracing-arch>

== Stages rerun by DVC <app-dvc>

#figure(
  table(
    columns: (auto, 1fr, 1fr, 1fr),
    align: (left, center, center, center),
    table.header([*Change in the PR*], [*Validate the judge*], [*Generate*], [*Judge + score*]),
    [`generation`], [reused], [rerun], [rerun],
    [`judge`], [rerun], [reused], [rerun],
    [`dataset`], [rerun], [rerun], [rerun],
    [Evaluation code], table.cell(colspan: 3)[stages whose code changed],
  ),
  caption: [Stages rerun by DVC depending on what a pull request changes.],
) <tab-dvc-reruns>

== Example trace in Langfuse <app-langfuse>

#figure(
  image("../resources/img/langfuse-capture.png", width: 90%),
  caption: [Example trace in the Langfuse interface showing request details, latency, and metadata.],
) <fig-langfuse-trace>
