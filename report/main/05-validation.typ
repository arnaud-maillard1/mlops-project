#import "../metadata.typ": *

= Results <chap-results>

// Budget : environ 1,5 page. Une section par objectif SMART (voir @sec-objectives) :
// atteint ou non, valeurs mesurées, écarts expliqués.

== Traceability (O1) <sec-results-o1>

*Target:* 100% of requests traced, P50 and P95 latency measured with 4 simulated users.

The tracing infrastructure was validated with a load test sending 4 × 10 = 40 concurrent requests to the LLM service. All requests were successfully traced in Langfuse (100% coverage). Latency percentiles were retrieved via the Langfuse Metrics API.

#figure(
  table(
    columns: (auto, auto),
    align: (left, center),
    table.header([*Metric*], [*Measured*]),
    [Requests traced], [40/40 (100%)],
    [P50 latency], [4.55 s],
    [P95 latency], [5.35 s],
  ),
  caption: [O1 traceability results (4 concurrent users, 10 requests each).],
) <tab-o1-results>

The P95 latency represents the worst-case response time experienced by 95% of users. The gap between P50 and P95 indicates the variability under concurrent load. With only 40 samples, the confidence interval on these percentiles is relatively wide; a larger load test would be needed for production capacity planning.

#figure(
  image("../resources/img/langfuse-capture.png", width: 100%),caption: [Example trace in the Langfuse interface showing request details, latency, and metadata.],
) <fig-langfuse-trace>

*Status: Achieved.* The tracing pipeline captures all requests with their configuration version and enables latency measurement under load.

== Annotated dataset (O2) <sec-results-o2>

*Target:* At least 60 cases, inter-annotator agreement κ ≥ 0.7.

The dataset holds 45 cases (29 train, 16 validation), below the target of 60. Since 45 cases were enough to run the whole loop end to end, the team stopped there, as selecting and annotating documents takes a lot of time. With only 16 validation cases, the agreement measures have wide confidence intervals and only a large difference between 2 versions can be significant.

A subset of 15 cases was double-annotated to measure inter-annotator agreement using Cohen's kappa.

#figure(
  table(
    columns: (auto, auto, auto, auto),
    align: (left, center, center, center),
    table.header([*Criterion*], [*κ*], [*95% CI*], [*Agreement*]),
    [Fidelity], [0.76], [\[0.31, 1.00\]], [93%],
    [Coverage], [0.63], [\[-0.06, 1.00\]], [93%],
    [Length], [1.00], [\[1.00, 1.00\]], [100%],
  ),
  caption: [Inter-annotator agreement on 15 double-annotated cases.],
) <tab-o2-kappa>

Fidelity and length exceed the κ ≥ 0.7 threshold, while coverage (κ = 0.63) falls slightly short. The wide confidence intervals reflect the small sample size. Despite the lower kappa for coverage, raw agreement remains high (93%), suggesting the criterion is interpretable but some edge cases are ambiguous.

== Reliable evaluation (O3) <sec-results-o3>

// Accord du juge avec les annotations humaines, critère par critère, avec intervalle
// de confiance.

== Automated comparison (O4) <sec-results-o4>

// Comparaison de vN+1 avec vN par le runner CI : écart de taux de réussite et
// significativité.
