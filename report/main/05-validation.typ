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

A subset of 15 cases was double-annotated (two annotators, independently, in the same Langfuse queue) to measure inter-annotator agreement using Cohen's kappa.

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

Qualitatively, all three criteria sit in the range conventionally interpreted as substantial to almost perfect inter-rater agreement (κ ≥ 0.6, @sec-judge-eval), in line with what the literature reports for human agreement on well-defined rating tasks @norman2026reliability. With only 15 double-annotated cases, however, the confidence intervals are too wide to distinguish "substantial" from "almost perfect", so these values should be read as indicative rather than precise.

== Reliable evaluation (O3) <sec-results-o3>

// Accord du juge avec les annotations humaines, critère par critère, avec intervalle
// de confiance.

== Automated comparison (O4) <sec-results-o4>

*Target:* Use a self-hosted CI runner to compare two versions under the same conditions. Report the difference in pass rates and its statistical significance.

We tested two system prompts in separate pull requests. We used only the training set to write each prompt. We considered a version significantly better if its overall pass rate increased and McNemar's test (@sec-ci) gave $p < 0.05$.

*summary-v2.* The original version (summary-v1) had no system prompt. Annotators found that 25 of its 29 training summaries were too short or too long. Requests for "a few sentences" led to short answers. Requests for context and implications often led to long answers with several sections.

The new prompt asked for 150 to 250 words regardless of the length requested by the user. The overall validation pass rate rose from 19% to 88%. The new version gained 11 cases and lost none ($p = 0.001$). We merged the pull request and put summary-v2 into production.

*summary-v3.* The training set contained only answers from summary-v1. We therefore ran summary-v2 manually on the same 29 cases. The judge marked 24 as passing all criteria. Some answers added outside information when asked for context and implications. One exceeded the word limit. Others omitted the document type or publisher.

We revised the prompt to address these errors. On the validation set, summary-v3 passed all 16 cases compared with 14 for summary-v2. The gain of 2 cases was not significant ($p = 0.5$). We closed the pull request without merging it.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto),
    align: (left, center, center, center, center, center),
    table.header([*Criterion*], [*v1*], [*v2*], [*p (v2 vs v1)*], [*v3*], [*p (v3 vs v2)*]),
    [All criteria], [19%], [88%], [0.001], [100%], [0.500],
    [Fidelity], [81%], [88%], [1.000], [100%], [0.500],
    [Coverage], [81%], [100%], [0.250], [100%], [1.000],
    [Length], [19%], [100%], [< 0.001], [100%], [1.000],
  ),
  caption: [Pass rates on 16 validation cases and two-sided p-values from McNemar's exact test.],
) <tab-o4-comparison>

Most of the gain from summary-v1 to summary-v2 came from meeting the word limit (@tab-o4-comparison). Only 3 of the 16 original summaries met it. All 16 met it with summary-v2, though 2 failed the fidelity check. Neither fidelity nor coverage improved significantly.

The small validation set limited what we could learn from summary-v3. With summary-v2 already passing 14 of 16 cases, even a perfect version could gain only 2. McNemar's exact test requires at least 6 gains with no losses to reach $p < 0.05$. We need more validation cases to detect smaller improvements.

*Status: Achieved.* For both pull requests, the CI runner reported the change in pass rate and its p-value overall and for each criterion.
