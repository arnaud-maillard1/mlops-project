# How to evaluate a Judge?

<div class="mt-6 text-lg">

If we use an LLM to judge answers... **who judges the judge?**

</div>

<div v-click class="mt-6 p-4 bg-amber-50 rounded-lg">

**The ground truth problem**

We compare the judge to human annotations — but humans often **disagree among themselves**.

</div>

<div v-click class="mt-4 p-4 bg-blue-50 rounded-lg">

**The capability ceiling**

A model can only judge well what it can **understand and solve**.

→ Weak models make weak judges.

</div>

<div class="absolute bottom-4 left-14 text-xs opacity-60">
Sources: JudgeBench (ICLR 2025) · No Free Labels (2025)
</div>

<!--
- No perfect ground truth: expert vs crowd annotators disagree
- Judging requires domain competence: correlation between solving and judging
-->

---

# Four dimensions to evaluate a judge

<div class="grid grid-cols-2 gap-4 mt-4">

<div v-click class="p-4 bg-blue-50 rounded-lg">

**1. Human alignment**

Does it agree with human evaluators? _(Cohen's kappa)_

</div>

<div v-click class="p-4 bg-green-50 rounded-lg">

**2. Accuracy**

Can it judge complex tasks correctly? _(JudgeBench)_

</div>

<div v-click class="p-4 bg-yellow-50 rounded-lg">

**3. Reliability**

Is it consistent across multiple runs?

</div>

<div v-click class="p-4 bg-red-50 rounded-lg">

**4. Bias & Robustness**

Free from systematic preferences? _(CALM: 12 biases)_

</div>

</div>

<div v-click class="mt-4 p-3 bg-gray-100 rounded-lg text-center">

**Takeaway:** Never trust a single judgment — aggregate, vary prompts, swap positions

</div>

<div class="absolute bottom-4 left-14 text-xs opacity-60">
Sources: CALM framework (2024) · JudgeBench (ICLR 2025) · One Token to Fool (2025)
</div>

<!--
- Human alignment: compare to human annotations, but humans disagree
- Accuracy: strong models needed for complex tasks (math, coding)
- Reliability: same inputs can give different outputs
- Bias: position, verbosity, self-enhancement; Robustness: adversarial tokens
- Best practice: treat LLM judges as noisy signals, not oracles
-->
