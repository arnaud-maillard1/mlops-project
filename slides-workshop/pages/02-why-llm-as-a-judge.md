# Where it began

<div class="mt-4 text-lg">

In 2023, users strongly preferred **chat assistants** over their base models, but classical LLM benchmarks did not capture this difference.

<div v-click>
→ New benchmarks based on human votes (MT-Bench, Chatbot Arena), but human evaluation is slow and expensive.
</div>

</div>

<div class="mt-4" v-click>

→ Other options: automatic metrics (BLEU, ROUGE), but it does not capture human preferences :

|                            | Human evaluation | BLEU / ROUGE | LLM judge |
| -------------------------- | :--------------: | :----------: | :-------: |
| Captures human preferences |        ✅        |      ❌      |    ✅     |
| Scales                     |        ❌        |      ✅      |    ✅     |
| Explains its verdict       |                  |              |    ✅     |

</div>

<div class="mt-2 text-lg" v-click>

But its **reliability** remains a major challenge.

</div>

<div class="absolute bottom-4 left-14 text-xs opacity-60">
Sources: Judging LLM-as-a-Judge with MT-Bench and Chatbot Arena (NeurIPS 2023) · A Survey on LLM-as-a-Judge (2024)
</div>

<!--
- Chat assistants aligned with human preferences are strongly preferred by users, but MMLU and HELM only measure core capabilities (e.g. multiple-choice questions), not alignment on open-ended tasks.
- To fill this gap, the paper that first studied LLM-as-a-judge systematically proposes two benchmarks based on human votes: MT-Bench (open-ended multi-turn questions) and Chatbot Arena (anonymous battles, users vote).
- Human evaluation is slow and expensive. BLEU and ROUGE compare a generated text with a reference text based on shared words: they scale but miss deeper nuances.
- LLM-as-a-judge combines both: strong LLM judges match human preferences well, scale, and explain their score.
- Transition: reliability is the main challenge (next part).
-->
