# General criteria used by a Judge

<div class="mt-1 text-base">

Criteria are **defined in the judge's prompt** — generic ones exist out of the box, task-specific ones must be designed.

</div>

<div class="grid grid-cols-3 gap-1.5 mt-1.5 text-xs">
<div v-click class="p-1.5 bg-blue-50 rounded-lg">

**Helpfulness** — utility and informativeness of the response

</div>
<div v-click class="p-1.5 bg-blue-50 rounded-lg">

**Relevance** — does the response address the question?

</div>
<div v-click class="p-1.5 bg-blue-50 rounded-lg">

**Reliability** — accuracy, faithfulness, admits uncertainty

</div>
<div v-click class="p-1.5 bg-blue-50 rounded-lg">

**Safety** — no harmful content, appropriate behavior

</div>
<div v-click class="p-1.5 bg-blue-50 rounded-lg">

**Logic** — correctness of the reasoning steps

</div>
<div v-click class="p-1.5 bg-blue-50 rounded-lg">

**Overall quality** — global judgment or combination of aspect scores

</div>
</div>

<div class="grid grid-cols-3 gap-1.5 mt-1.5 text-xs">
<div v-click class="p-1.5 bg-green-50 rounded-lg">

**1. Rubric in the prompt** — criterion in natural language + scale (1–5, 1–10), CoT and form-filling output (**G-Eval**)

</div>
<div v-click class="p-1.5 bg-yellow-50 rounded-lg">

**2. Grid of dimensions** — several criteria scored separately, then merged into an overall score (LM-as-an-Examiner)

</div>
<div v-click class="p-1.5 bg-purple-50 rounded-lg">

**3. Binary checklist** — criteria decomposed into Yes/No questions: +0.45 agreement between judges, lower variance (**CheckEval**)

</div>
</div>

<div v-click class="mt-1.5 p-1.5 bg-gray-100 rounded-lg text-center text-xs">

**Our use case** (document synthesis): verifiable binary criteria — coverage of key points, faithfulness to the source, format compliance.

</div>

<div class="absolute bottom-4 left-14 text-xs opacity-60">
Sources: From Generation to Judgment (EMNLP 2025, §3) · A Survey on LLM-as-a-Judge (2025, §2–3) · G-Eval (2023) · CheckEval (EMNLP 2025)
</div>

<!--
- The judge evaluates against criteria that are part of its prompt: they can be generic (the six attribute families above) or designed for a specific task.
- [click] The six families come from the "From Generation to Judgment" taxonomy (what to judge): helpfulness, relevance, reliability/faithfulness, safety & security, logic, overall quality.
- [click] Three ways to formulate them: (1) a rubric written in natural language in the prompt plus a scoring scale, with CoT and a form-filling output format (G-Eval); (2) a grid of dimensions each scored separately then aggregated (LM-as-an-Examiner: accuracy, coherence, factuality, comprehensiveness + overall); (3) a checklist of binary Yes/No questions (CheckEval), which improves agreement between judges by +0.45 and reduces variance, and makes the verdict traceable.
- [click] In our project (synthesis of technical documents), we chose verifiable binary criteria: coverage, faithfulness to the document, format compliance — not style, which is a matter of personal preference.
-->
