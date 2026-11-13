# Basic LLM-as-a-Judge workflow

<script setup>
import workflowImg from '../images/judge-workflow.svg'
</script>

<img :src="workflowImg" class="mx-auto mt-2 w-3/5" alt="Basic LLM-as-a-judge workflow" />

<div class="grid grid-cols-2 gap-10 mt-4 text-base">
<div v-click>

### Candidate response(s)

- **Point-wise**: 1 response, scored
- **Pair-wise**: 2 responses, compared
- **List-wise**: more than 2 responses, compared together

</div>
<div v-click>

### Verdict

- **Score**: 1 to 5, 1 to 10, 0 to 1
  <br><span class="text-sm opacity-70">most widely used</span>
- **Yes / No** answer to a statement
- **Best response** among two or more
- **Ranking** of the responses

</div>
</div>

<div class="absolute bottom-4 left-14 text-xs opacity-60">
Adapted from Wikimedia Commons (CC0) · Sources: Judging LLM-as-a-Judge (2023) · A Survey on LLM-as-a-Judge (2024) · From Generation to Judgment (2024)
</div>

<!--
- An LLM judge is an LLM that evaluates an output against predefined criteria. Read the figure from left to right.
- Inputs: the question and one or more candidate responses; a reference answer can be added to the prompt when one exists.
- The prompt describes the task, the evaluation criteria and the expected verdict format, and may contain already-judged examples. The judge can be a general-purpose LLM or a model fine-tuned for judging.
- [click] Point-wise: the judge scores one response; it is less able to discern subtle differences between close responses. Pair-wise: the judge compares two responses; it scales poorly since the number of pairs grows quadratically with the number of compared models. List-wise: more than two responses compared together.
- [click] The verdict can be a score on a discrete or continuous scale (most widely used), a Yes/No answer, the selection of the best response, or a ranking, optionally with a justification.
-->
