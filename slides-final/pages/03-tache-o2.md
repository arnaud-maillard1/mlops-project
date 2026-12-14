---
layout: section
---

# 2 - Building the annotated dataset

---

# From 30 documents to an annotated dataset

<div class="flex items-stretch gap-2 mt-6 text-sm">

<div v-click class="phase">
  <div class="phase-title">① Select documents</div>
  <div class="step">30 open-access papers<br/>(PDF → plain text)</div>
</div>

<div v-after class="self-center text-2xl opacity-60">→</div>

<div v-click class="phase">
  <div class="phase-title">② Send requests</div>
  <div class="step">Documents sent with summarization requests<br/>(a few several times) → 45 traces in Langfuse</div>
</div>

<div v-after class="self-center text-2xl opacity-60">→</div>

<div v-click class="phase">
  <div class="phase-title">③ Annotate by hand</div>
  <div class="step">In Langfuse:<br/>YES / NO per criterion<br/>+ key points per document</div>
</div>

<div v-after class="self-center text-2xl opacity-60">→</div>

<div v-click class="phase">
  <div class="phase-title">④ Frozen dataset</div>
  <div class="step">45 cases<br/>29 train / 16 validation</div>
</div>

</div>

<div v-click class="mt-5 grid grid-cols-2 gap-4 text-sm">

<div class="px-3 py-2 rounded-lg bg-blue-50">

#### Three binary criteria

- **Coverage**: the summary contains every key point written by the annotator
- **Fidelity**: nothing invented — every statement is supported by the document
- **Length**: 150–250 words

</div>

<div class="px-3 py-2 rounded-lg bg-gray-50 border border-gray-200">

#### Key points

Written by the annotator **before** reading the summary (usually 4–5 per document). They make coverage objective: it is judged against them, not against what the judge thinks is important.
To note is that, we did not have proper guidelines to how to properly make the annotations, which was not always consistent.

</div>

</div>

<style>
.phase {
  flex: 1;
  padding: 0.6rem;
  border-radius: 0.5rem;
  background: #f9fafb;
  border: 1px solid #d1d5db;
}
.phase-title {
  font-weight: 700;
  margin-bottom: 0.5rem;
  text-align: center;
}
.step {
  padding: 0.3rem 0.5rem;
  border-radius: 0.375rem;
  background: #eef2ff;
  border: 1px solid #a5b4fc;
  text-align: center;
  line-height: 1.3;
}
</style>

---

# Inter-annotator agreement: can we trust the labels?

<div class="text-lg mt-2">κ = agreement between two raters, corrected for chance (0 = chance, 1 = perfect). 15 cases annotated by two annotators.</div>

<div class="grid grid-cols-9 gap-10 mt-5 text-sm">
<div class="col-span-5">

| Criterion | κ | 95 % CI | Raw agreement |
|---|---|---|---|
| Fidelity | **0.76** | \[0.31, 1.00\] | 93 % |
| Coverage | 0.63 | \[-0.06, 1.00\] | 93 % |
| Length | **1.00** | \[1.00, 1.00\] | 100 % |

Target: κ ≥ 0.7 on every criterion.

<div class="text-xs opacity-70 mt-1">95 % CI = plausible range for the true κ — wide here because only 15 cases were double-annotated.</div>

</div>
<div class="col-span-4">

<div v-click class="px-3 py-2 rounded-lg bg-amber-50 border border-amber-200">

#### Result: partly achieved

- **45 of 60** target cases — from the 30 documents (29 train / 16 validation)
- Coverage κ = 0.63 < 0.7 → some cases are ambiguous between annotators

</div>

</div>
</div>
