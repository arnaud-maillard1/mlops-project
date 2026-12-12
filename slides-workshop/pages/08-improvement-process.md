# Improvement process: V0 and next iterations

<div class="flex items-stretch gap-2 mt-6 text-sm">

<div v-click class="phase">
  <div class="phase-title">① Collect <span class="tag">O1</span> <span class="tag">O2</span></div>
  <div class="step">Production vN<br/>traced in Langfuse</div>
  <div class="arrow">↓</div>
  <div class="step">Selected traces<br/>YES / NO on fidelity, coverage and format</div>
  <div class="arrow">↓</div>
  <div class="step">Dataset<br/>train / val</div>
</div>

<div v-after class="self-center text-2xl opacity-60">→</div>

<div v-click class="phase">
  <div class="phase-title">② Trust the judge <span class="tag">O3</span></div>
  <div class="step !bg-amber-100 !border-amber-500">Judge vs human labels<br/>on val: k ≥ 0.6</div>
  <div class="text-xs opacity-70 mt-2 text-center">judge prompt tuned on train only</div>
</div>

<div v-after class="self-center text-2xl opacity-60">→</div>

<div v-click class="phase">
  <div class="phase-title">③ Improve in the CI runner <span class="tag">O4</span></div>
  <div class="step">vN+1<br/>by hand / DSPy</div>
  <div class="arrow">↓</div>
  <div class="step !bg-blue-100 !border-blue-500">Judge grades vN & vN+1<br/>on val</div>
  <div class="arrow">↓</div>
  <div class="step">Significant gain?<br/><span class="text-xs opacity-70">no → new vN+1</span></div>
</div>

</div>

<div v-after class="mt-2 text-center text-sm opacity-80">
↺ yes → <b>manual promotion</b>: vN+1 becomes the new production version
</div>

<div v-click class="mt-4 grid grid-cols-3 gap-3 text-xs">
<div class="p-2 bg-gray-100 rounded border-2 border-gray-500"><b>It. 1: V0 baseline</b> ← we are here<br/>LLM deployed on both GPUs, first hand-written system prompt (V0)</div>
<div class="p-2 bg-gray-50 rounded"><b>It. 2: Judge</b><br/>annotated dataset, judge validated (O1–O3)</div>
<div class="p-2 bg-gray-50 rounded"><b>It. 3: Comparisons</b><br/>vN+1 vs vN, automated in CI (O4)</div>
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
.tag {
  font-weight: 400;
  font-size: 0.75rem;
  opacity: 0.6;
}
.step {
  padding: 0.3rem 0.5rem;
  border-radius: 0.375rem;
  background: #eef2ff;
  border: 1px solid #a5b4fc;
  text-align: center;
  line-height: 1.3;
}
.arrow {
  text-align: center;
  line-height: 1.1;
  opacity: 0.6;
}
</style>

<!--
- Read left to right. Everything is versioned in Git (params.yaml, dataset, judge prompt), so every score can be traced back and replayed.
- [click] ① Every request is traced in Langfuse; we select a sample of summary traces; developers annotate them YES/NO per criterion; frozen dataset split into train / val.
- [click] ② First job of the judge (amber): validated against the human labels — can we trust it?
  Cohen's k = agreement between judge and humans, minus the agreement expected by chance: k = (p_o − p_e) / (1 − p_e), with p_o the observed agreement and p_e the chance agreement. Example: 85 % of summaries are good and a lazy judge always says YES → p_o = 0.85, p_e = 0.85, k = 0. Scale: 0 = chance, 0.4–0.6 moderate, 0.6–0.8 substantial (our target), > 0.8 almost perfect, 1 = perfect. We use it because our labels are binary and mostly YES, so raw agreement looks high even for a useless judge.
- [click] ③ Second job (blue): grades vN and vN+1 on the val set — is the new version better? Run by the self-hosted CI runner when params.yaml changes. Promotion stays manual, only with a significant gain; then the loop starts again.
- [click] Timeline: today we present the plan and V0; tracing + baseline by 23.11.
- The O1 to O4 tags point to the objectives on the next slide. Transition: how do we know each step works? With SMART objectives.
-->
