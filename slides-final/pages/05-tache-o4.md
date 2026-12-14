---
layout: section
---

# 4 - Automating evaluation and comparison in CI

---
clicks: 4
---

# How we test a new prompt

<div class="text-xl mt-3">Each pull request starts a GitHub Actions workflow.</div>

<CiWorkflow class="mt-5" :step="$clicks" />

<div v-click="4" class="mt-5 text-center text-xl text-[#00609c]">We compare both prompts on the same documents with the same judge.</div>

<!--
We propose each new prompt in a pull request. GitHub Actions first checks what changed.

[click] A pull request that changes both the prompt and the judge or the dataset is rejected. We would have to split it so we could measure the effect of the prompt alone. If nothing relevant changed, the evaluation is skipped.

[click] Otherwise our self-hosted runner takes over. It has access to the local model. It checks the model name and runs the evaluation. We reuse the results from the production version for the same documents.

[click] The runner commits the results and posts the comparison on the pull request.

[click] We then decide whether to merge it.
-->

---

# A word limit raised the pass rate from 19% to 88%

<div class="mt-4 text-xl">A summary passes if it meets all three criteria for fidelity, coverage and length.</div>

<div class="mt-9 grid items-center gap-y-7 gap-x-5" style="grid-template-columns: 225px 1fr 145px">
  <div><strong>v1</strong><br>No system prompt</div>
  <div class="bg-slate-100"><div class="bg-slate-500 text-white text-right pr-3 py-2 font-semibold" style="width:18.75%">19%</div></div>
  <div>3 of 16<br><span class="text-sm text-slate-600">Baseline</span></div>
  <div><strong>v2</strong><br>Require 150 to 250 words</div>
  <div class="bg-slate-100"><div class="bg-[#00609c] text-white text-right pr-3 py-2 font-semibold" style="width:87.5%">88%</div></div>
  <div>14 of 16<br><span class="text-sm text-slate-600">Merged, p = 0.001</span></div>
  <div><strong>v3</strong><br>Clarify what to include</div>
  <div class="bg-slate-100"><div class="bg-[#a9cde4] text-[#164968] text-right pr-3 py-2 font-semibold" style="width:100%">100%</div></div>
  <div>16 of 16<br><span class="text-sm text-slate-600">Closed, p = 0.5</span></div>
</div>

<!--
We wrote both prompts using only the training set. Of the 29 original training summaries, 25 were too short or too long. So the first change was simple. We asked for 150 to 250 words even when the user requested a different length.

All 16 validation summaries then met the word limit. Two still failed the fidelity check. We merged v2 after it gained 11 cases without losing any. Neither fidelity nor coverage improved significantly, so the gain came from length alone.

For v3 we used errors from a separate run on the training set. We asked the model to avoid outside information and identify the document and its publisher. It passed every validation case. So why did we keep v2?
-->

---

# Why wasn’t 100% enough?

<div class="mt-5 text-xl">With 14 of 16 cases already passing, v3 could gain at most two.</div>

<div class="mt-10 flex gap-2" role="img" aria-label="14 cases passed both versions. Two more passed only with v3.">
  <div v-for="i in 16" :key="i" class="flex-1 h-16 flex items-center justify-center text-2xl font-semibold" :style="{ background: i <= 14 ? '#dcecf6' : '#00609c', color: i <= 14 ? '#164968' : 'white' }">{{ i <= 14 ? '✓' : '+' }}</div>
</div>
<div class="flex justify-between mt-3 text-[#00609c]"><span>14 passed both versions</span><strong>2 gained</strong></div>

<div class="mt-10 text-xl leading-relaxed">
  <div>Two gains and no losses gave <strong>p = 0.5</strong>.</div>
  <div>With no losses, we need <strong>at least six gains</strong> for p &lt; 0.05.</div>
</div>

<div class="mt-8 text-xl text-[#00609c]">We kept v2. A larger validation set would help us detect smaller gains.</div>

<!--
McNemar’s exact test looks only at cases where the two versions disagree. It asks how surprising the split between gains and losses would be if both were equally likely.

Here we had just two disagreements. Think of flipping a coin twice. Half the time both flips land on the same side. That gives us a two-sided p-value of 0.5.

Even a perfect score could not reach our threshold on this dataset. We need more validation cases to tell whether a small improvement is reliable.
-->
