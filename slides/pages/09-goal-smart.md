# Goal: make the objectives SMART

<div class="flex justify-center gap-2 mt-1 text-sm">
  <span class="px-2 rounded bg-blue-200"><b>S</b>pecific</span>
  <span class="px-2 rounded bg-green-200"><b>M</b>easurable</span>
  <span class="px-2 rounded bg-amber-200"><b>A</b>chievable</span>
  <span class="px-2 rounded bg-purple-200"><b>R</b>elevant</span>
  <span class="px-2 rounded bg-red-200"><b>T</b>ime-bound</span>
</div>

<div class="mt-3 text-center">
  <span v-mark="{ at: 5, type: 'highlight', color: '#fecaca', multiline: true }">By 14.12.2026, </span>
  <span v-mark="{ at: 1, type: 'highlight', color: '#bfdbfe', multiline: true }">a reliable and reproducible LLM judge that automatically grades the local LLM's summaries and compares two versions of its configuration. </span>
</div>

<div class="grid grid-cols-2 gap-3 mt-3 text-sm">

<div class="p-3 bg-gray-50 rounded-lg border border-gray-200">
  <b>O1: Traceability</b><br/>
  <span v-mark="{ at: 5, type: 'highlight', color: '#fecaca', multiline: true }">By 23.11, </span>
  <span v-mark="{ at: 1, type: 'highlight', color: '#bfdbfe', multiline: true }">trace every summary request with its configuration version, </span>
  <span v-mark="{ at: 3, type: 'highlight', color: '#fde68a', multiline: true }">using LiteLLM's built-in Langfuse callback: </span>
  <span v-mark="{ at: 2, type: 'highlight', color: '#bbf7d0', multiline: true }">100 % of requests traced, latency p50 and p95 measured with 4 simulated users. </span>
  <span v-mark="{ at: 4, type: 'highlight', color: '#e9d5ff', multiline: true }">Without the version, no evaluation is usable. </span>
</div>

<div class="p-3 bg-gray-50 rounded-lg border border-gray-200">
  <b>O2: Reproducibility</b><br/>
  <span v-mark="{ at: 5, type: 'highlight', color: '#fecaca', multiline: true }">By 30.11, </span>
  <span v-mark="{ at: 1, type: 'highlight', color: '#bfdbfe', multiline: true }">rebuild the system from a clean clone and rerun the evaluation, </span>
  <span v-mark="{ at: 3, type: 'highlight', color: '#fde68a', multiline: true }">thanks to Docker and configuration and data versioned in Git: </span>
  <span v-mark="{ at: 2, type: 'highlight', color: '#bbf7d0', multiline: true }">the pass rate varies by at most 3 points over 3 runs. </span>
  <span v-mark="{ at: 4, type: 'highlight', color: '#e9d5ff', multiline: true }">Reproducible results stay comparable over time. </span>
</div>

<div class="p-3 bg-gray-50 rounded-lg border border-gray-200">
  <b>O3: Reliable judge</b><br/>
  <span v-mark="{ at: 5, type: 'highlight', color: '#fecaca', multiline: true }">By 07.12, </span>
  <span v-mark="{ at: 1, type: 'highlight', color: '#bfdbfe', multiline: true }">a judge that agrees with human labels on fidelity, coverage and format, </span>
  <span v-mark="{ at: 3, type: 'highlight', color: '#fde68a', multiline: true }">with binary, verifiable criteria and a small set annotated by the team: </span>
  <span v-mark="{ at: 2, type: 'highlight', color: '#bbf7d0', multiline: true }">Cohen's k ≥ 0.6 on each criterion, on held-out data. </span>
  <span v-mark="{ at: 4, type: 'highlight', color: '#e9d5ff', multiline: true }">An unreliable judge makes every score worthless. </span>
</div>

<div class="p-3 bg-gray-50 rounded-lg border border-gray-200">
  <b>O4: Automated comparison</b><br/>
  <span v-mark="{ at: 5, type: 'highlight', color: '#fecaca', multiline: true }">By 14.12, </span>
  <span v-mark="{ at: 1, type: 'highlight', color: '#bfdbfe', multiline: true }">compare vN+1 with vN on the val set under the same conditions, </span>
  <span v-mark="{ at: 3, type: 'highlight', color: '#fde68a', multiline: true }">with the self-hosted CI runner reusing the O3 judge: </span>
  <span v-mark="{ at: 2, type: 'highlight', color: '#bbf7d0', multiline: true }">pass-rate gap and statistical significance reported. </span>
  <span v-mark="{ at: 4, type: 'highlight', color: '#e9d5ff', multiline: true }">This turns the judge into a decision. </span>
</div>

</div>

<!--
- Overall goal in one sentence; the four objectives give the success criteria. Each sentence follows the same pattern: when, what, how, the target, why.
- [click] Specific: what each objective delivers (tracing, rebuild, agreeing judge, comparison).
- [click] Measurable: the targets. O3 uses Cohen's k, not raw agreement: slide 05 quoted > 80 % agreement, measured on pairwise comparisons where chance is low. Our labels are binary and mostly YES: a judge that always says YES would reach 85 % agreement, but k = 0 (slide 06). Same three criteria as slide 04.
- [click] Achievable: each one relies on tools we already have or a small, bounded effort.
- [click] Relevant: why each matters. The judge is the served model itself (self-enhancement bias, slide 05): accepted trade-off, measured via the false-YES rate.
- [click] Time-bound: one objective per week until the final presentation. O2 checks results are stable, not correct; the judge is validated after (O3). Thresholds are starting values, adjusted once the baseline is measured.
-->
