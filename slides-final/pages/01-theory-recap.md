# Theory Recap

<div class="grid grid-cols-2 gap-8 mt-4">
<div>

### The Problem

You build a chatbot. Users love it... or hate it. **How do you know?**

- BLEU/ROUGE → miss semantic nuances
- Human eval → expensive, slow, doesn't scale
- **LLM-as-a-Judge** → best of both worlds

</div>
<div>

### The Insight

> "Use a smart model to evaluate other models"

| Mode | When to use |
|------|-------------|
| **Point-wise** | Quick scoring (1-5 stars) |
| **Pair-wise** | "Which is better, A or B?" |
| **List-wise** | Ranking N candidates |

</div>
</div>

<div class="mt-4 p-3 bg-blue-50 rounded-lg text-center">

**Key stat**: Strong judges reach **>80% agreement** with humans — same as human-human agreement!

</div>

<div class="absolute bottom-4 left-14 text-xs opacity-60">
Zheng et al., "Judging LLM-as-a-Judge with MT-Bench and Chatbot Arena" (NeurIPS 2023) · Gu et al., "A Survey on LLM-as-a-Judge" (2024)
</div>

---

# But... Can We Trust the Judge?

<div class="grid grid-cols-2 gap-6 mt-2 text-sm">
<div>

### Known Biases

| Bias | What happens |
|------|--------------|
| **Position** | First answer often wins |
| **Verbosity** | Longer = better? No! |
| **Self-enhancement** | "My outputs are great" |

<div class="mt-3"></div>

> Swap positions, use few-shot, add CoT

</div>
<div>

### Measuring Trust: Cohen's Kappa

> Don't use raw accuracy - Use **κ** (kappa):

<div class="text-center my-2 font-mono text-base">κ = (observed - chance) / (1 - chance)</div>

| κ value | Interpretation |
|---------|----------------|
| 0 | Random agreement |
| 0.4–0.6 | Moderate |
| **≥ 0.6** | **Substantial** |
| ≥ 0.8 | Almost perfect |

</div>
</div>

<div class="mt-2 p-2 bg-amber-50 rounded text-xs text-center">

**Takeaway**: Never trust a single judgment — validate your judge like any ML model

</div>

<div class="absolute bottom-4 left-14 right-14 text-xs opacity-60">
Lee et al., "CheckEval" (EMNLP 2025) · Tan et al., "JudgeBench" (ICLR 2025) · Cohen (1960)
</div>
