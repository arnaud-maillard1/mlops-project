# Strengths and limits

<div class="grid grid-cols-2 gap-3 mt-1 text-sm">
<div v-click>

**Strengths**

- **Scalable & cheap** vs slow, costly human annotation
- **Explainable**: verdict comes with a justification
- **Human-aligned**: strong judges reach **> 80 % agreement** with humans — the same level as human–human agreement

</div>
<div v-click>

**Limits**

- **Position bias**: verdict flips when the order is swapped (GPT-4 consistent in only ~65 % of cases)
- **Verbosity bias**: prefers longer answers even with no new content ("repetitive list" attack: 91 % failure)
- **Self-enhancement**: favors its own outputs (+10–25 % win rate)
- **Weak on math/reasoning**: misjudges answers it could solve itself

</div>
</div>

<div v-click class="mt-2 p-2 bg-amber-50 rounded-lg text-sm">

**Mitigations:** swap positions → tie on disagreement · few-shot examples · CoT + **reference-guided** judging (math failure 70 % → 15 %) · structured output · fine-tuned judge

</div>

<div v-click class="mt-2 p-1.5 bg-gray-100 rounded-lg text-center text-xs">

**2025–2026 view**: biases persist (length, authority, egocentric); adversarial text can flip verdicts → the judge is a **noisy signal**: meta-evaluate it (next slide).

</div>

<div class="absolute bottom-4 left-14 text-xs opacity-60">
Sources: Judging LLM-as-a-Judge with MT-Bench and Chatbot Arena (NeurIPS 2023, §3.3–3.4) · A Survey on LLM-as-a-Judge (2025, §4.2, §6) · From Generation to Judgment (2025, §7.1)
</div>

<!--
- [click] Strengths: scalability and cost vs human evaluation, explainability (score + explanation), and high agreement of strong judges with humans (>80 %, on par with human-human agreement, Zheng et al. 2023).
- [click] Limits identified since the foundational paper: position bias (verdict flips when swapping order; only GPT-4 consistent >60 %), verbosity bias (repetitive-list attack), self-enhancement bias (judge favors its own generations), and limited capability on math/reasoning (misled by the candidate answers even when it can solve the question itself).
- [click] Mitigations from §3.4: conservative swapping (call the judge twice, tie if inconsistent), few-shot judge examples (consistency 65 % -> 77.5 %), CoT judge and reference-guided judge (failure rate on math 14/20 -> 3/20), fine-tuning a dedicated judge model.
- [click] Recent surveys (2025 versions) confirm these biases persist in current frontier models — plus authority/citation and egocentric biases — and that adversarial phrases can flip judgments. Hence: never trust a single judgment; validate the judge against human labels (next slide).
-->
