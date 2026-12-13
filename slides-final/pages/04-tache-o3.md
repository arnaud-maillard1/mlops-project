---
layout: section
---

# 3 - Evaluating a version with a reliable judge

---

# First trust the judge, then use it

<script setup>
import pipelineImg from '../images/eval-pipeline.drawio.svg'
</script>

<style>
h3 + p, h4 + p { margin-top: 0.25rem; }
.rounded-lg > p:last-child { margin-bottom: 0.25rem; }
</style>

<div class="grid grid-cols-9 gap-6 mt-2">
<div class="col-span-4 text-sm">

<div class="px-3 py-2 rounded-lg bg-blue-50">

#### Goal:
Compare the judge with the human annotations → **Cohen's κ**

</div>

<div v-click="1" class="px-3 py-2 mt-2 rounded-lg bg-blue-50">

#### Our target:
**κ ≥ 0.6**

</div>

<div v-click="2" class="px-3 py-2 mt-2 rounded-lg bg-gray-50 border border-gray-200">

#### One pipeline, 2 paths

<div v-click="3" class="mt-1"><b class="text-orange-600">1. Validate the judge</b>: the judge grades the <i>annotated</i> answers → κ against the human labels</div>

<div v-click="4" class="mt-2"><b class="text-orange-600">2. Generate → Judge → Score</b>: once validated, it grades the answers of a new configuration</div>
</div>

<div v-click="5" class="px-3 py-2 mt-2 rounded-lg bg-gray-50 border border-gray-200 text-sm">

#### Tools

Runs only what changed: <simple-icons-dvc class="inline text-[#945DD6]" /> DVC<br>
Versioned results: <simple-icons-git class="inline text-[#F05032]" /> Git

</div>

</div>

<div v-click="2" class="col-span-5">
<div class="relative">

<img :src="pipelineImg" class="block w-full" alt="Evaluation pipeline" />

<!-- path outlines, in the coordinates of the diagram (viewBox 722 × 580) -->
<svg viewBox="0 0 722 580" class="absolute inset-0 w-full h-full pointer-events-none" style="overflow: visible">
  <g v-click="[3, 4]">
    <path d="M68 25 H243 V150 H265 V356 H12 V150 H68 Z" fill="none" stroke="#f97316" stroke-width="4" stroke-linejoin="round" />
    <circle cx="12" cy="150" r="18" fill="#f97316" />
    <text x="12" y="158" text-anchor="middle" fill="white" style="font-size: 24px; font-weight: bold; line-height: 1">1</text>
  </g>
  <g v-click="4">
    <path d="M447 25 H645 V145 H697 V495 H228 V145 H447 Z" fill="none" stroke="#f97316" stroke-width="4" stroke-linejoin="round" />
    <circle cx="228" cy="145" r="18" fill="#f97316" />
    <text x="228" y="153" text-anchor="middle" fill="white" style="font-size: 24px; font-weight: bold; line-height: 1">2</text>
  </g>
</svg>

</div>


</div>
</div>

---

# The judge on a real case

<style>
h4 + p, h4 + ol, h4 + table { margin-top: 0.25rem; }
.rounded-lg > p:last-child, .rounded-lg > ol { margin-bottom: 0.25rem; }
li { margin: 0 !important; line-height: 1.3; }
p { line-height: 1.4 !important; }
ol { padding-left: 1.25rem; }
td, th { padding: 0.15rem 0.5rem !important; }
.slidev-code { font-size: 0.65rem !important; line-height: 1.3 !important; margin: 0.25rem 0 !important; }
</style>

<div class="grid grid-cols-[1fr_auto_1fr] gap-3 mt-1 text-xs">
<div>

<div class="text-xs font-bold uppercase tracking-wide text-blue-700 mb-1">Given to the judge</div>

<div class="px-3 py-2 rounded-lg bg-blue-50">

#### Document
Eawag, Swiss Federal Institute of Aquatic Science and Technology (2022). *Use of thermal energy from lakes and rivers*. Fact sheet.<br>

</div>

<div v-click="1" class="px-3 py-2 mt-2 rounded-lg bg-blue-50">

#### Key points (written by the annotator)
1. Water thermal energy
2. Lake and rivers
3. Thermal pollution
4. Consequences to life organisms
5. Withdrawal and discharge

</div>

<div v-click="2" class="px-3 py-2 mt-2 rounded-lg bg-blue-50">

#### Summary to evaluate
\[…\] The document also outlines Swiss legal requirements on maintaining near-natural temperature conditions and limiting temperature changes \[…\]

**Word count**: 82, counted by code

</div>

</div>

<div v-click="3" class="flex items-center text-3xl text-gray-400">➜</div>

<div>

<div v-click="3" class="text-xs font-bold uppercase tracking-wide text-orange-600 mb-1">Verdict of the judge</div>

<div v-click="3" class="px-3 py-2 rounded-lg bg-orange-50 border border-orange-200">

#### Judge output (JSON)
Formatted response asked by the judge prompt:
```json
"supporting_quotes": [
  …,
  "… must not alter the temperature in a
   watercourse by more than 3°C …" ],
"key_points_found": [true, true, true, true, true],
"fidelity": true, "coverage": true, "length": false
```

</div>

<div v-click="4" class="px-3 py-2 mt-2 rounded-lg bg-gray-50 border border-gray-200">

#### Judge vs human

| | Fidelity | Coverage | Length |
|---|---|---|---|
| Judge | ✅ | ✅ | ❌ (82 words) |
| Human | ✅ | ✅ | ❌ |

</div>

</div>
</div>

---

# Validating our judge on our dataset
judge-v3, dataset v2, 16 validation cases

<style>
h4 + p, h4 + table, h4 + ul, h4 + div { margin-top: 0.25rem; }
.rounded-lg > p:last-child, .rounded-lg > ul { margin-bottom: 0.25rem; }
td, th { padding: 0.2rem 0.5rem !important; }
</style>

<div class="grid grid-cols-9 gap-10 mt-2 text-sm">
<div class="col-span-5">

<div class="px-3 py-2 rounded-lg bg-blue-50">

#### Judge vs human
per criterion

| Criterion | κ | 95 % CI | Agreement |
|---|---|---|---|
| Fidelity | **0.60** | \[0.08, 1.00\] | 88 % |
| Coverage | **0.67** | \[0.25, 1.00\] | 88 % |
| Length | **1.00** | \[1.00, 1.00\] | 100 % |

</div>

</div>
<div class="col-span-4">

<div v-click="1" class="px-3 py-2 rounded-lg bg-gray-50 border border-gray-200">

#### Fidelity, judge vs human

| | Human ✅ | Human ❌ |
|---|---|---|
| Judge ✅ | 12 | **2** |
| Judge ❌ | 0 | 2 |

</div>

</div>
</div>

<!-- arrow from the Fidelity row to the confusion matrix, in slide coordinates (980 wide) -->
<Arrow v-click="1" x1="440" y1="240" x2="553" y2="195" color="#f97316" width="3" />

<div v-click="2" class="px-3 py-2 mt-3 rounded-lg bg-orange-50 border border-orange-200 text-sm">

#### Lessons

<div class="grid grid-cols-4 gap-3">

<div v-click="2" class="p-2 rounded-lg bg-white border border-orange-200">

**Agreement ≠ κ**<br>
88 % looks good, but κ = 0.60 once chance agreement is removed

</div>

<div v-click="3" class="p-2 rounded-lg bg-white border border-orange-200">

**Validated, but borderline**<br>
κ ≥ 0.6 on every criterion, fidelity exactly at 0.60 → improvable

</div>

<div v-click="4" class="p-2 rounded-lg bg-white border border-orange-200">

**Self-enhancement?**<br>
2 false positives, 0 false negatives → too kind to its own answers (same model)

</div>

<div v-click="5" class="p-2 rounded-lg bg-white border border-orange-200">

**Only 16 cases**<br>
CI \[0.08, 1.00\] → passed, but barely proven

</div>

</div>
</div>
