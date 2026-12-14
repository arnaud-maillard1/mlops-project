#import "../metadata.typ": *

= Conclusion <chap-conclusion>

// Budget : environ 0,5 page. Bilan par rapport aux objectifs (@sec-objectives),
// limites du projet, suite possible.

We have illustrated in this report that the improvement loop runs end to end: requests are traced in Langfuse, a frozen dataset is built from annotated traces, the judge is validated against the human labels before use, and every pull request changing the configuration is compared with the production version by the CI runner. Putting a configuration in production remains a human decision: merging the pull request.

#figure(
  table(
    columns: (auto, 1fr, auto),
    align: (left, left, center),
    table.header([*Objective*], [*Result*], [*Status*]),
    [O1 Traceability], [40/40 requests traced, p50 = 4.55 s, p95 = 5.35 s], [Achieved],
    [O2 Annotated dataset], [45 of 60 cases; inter-annotator κ from 0.63 to 1.00], [Partly],
    [O3 Reliable judge], [κ from 0.60 to 1.00 against human labels on 16 validation cases], [Achieved],
    [O4 Automated comparison], [pass rate and p-value reported on every PR; summary-v2 merged (19% → 88%, p = 0.001)], [Achieved],
  ),
  caption: [Objectives and their status (@sec-objectives).],
) <tab-conclusion-objectives>

Three results stand out. Binary, verifiable criteria with human-written key points produced reliable labels: inter-annotator κ reaches 1.00 on length and 0.76 on fidelity. The validated judge was good enough to drive a real decision: requiring 150–250 words raised the validation pass rate from 19% to 88% (p = 0.001) and was merged. The main limit is the small validation set: with 16 cases, the confidence intervals on κ are wide, and McNemar's test needs at least 6 gains with no losses to reach $p < 0.05$, so even a perfect configuration could not be shown significantly better than summary-v2 (p = 0.5. The loop therefore tells us when a new prompt is better, and when we cannot tell yet.

The next step is to annotate more cases. Later, the same judge could also score live production traces, closing the monitoring loop. The self-enhancement bias of a self-judging model stays measured rather than removed: on fidelity, the judge accepted 2 summaries the humans rejected and rejected none.
