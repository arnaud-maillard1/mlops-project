---
layout: section
---

# Conclusion

---

# A working improvement loop

<div class="mt-8 grid items-center gap-y-5 gap-x-6 text-lg" style="grid-template-columns: 250px 1fr 120px">
  <div><strong>O1</strong> Traceability</div>
  <div>40 of 40 requests traced, latency measured under load</div>
  <div class="text-center py-1 rounded bg-[#00609c] text-white font-semibold">Achieved</div>
  <div><strong>O2</strong> Annotated dataset</div>
  <div>45 of 60 cases, coverage κ = 0.63, target 0.7</div>
  <div class="text-center py-1 rounded bg-[#fff2cc] text-[#7a5c00] font-semibold">Partly</div>
  <div><strong>O3</strong> Reliable judge</div>
  <div>κ from 0.60 to 1.00 per criterion, target 0.6</div>
  <div class="text-center py-1 rounded bg-[#00609c] text-white font-semibold">Achieved</div>
  <div><strong>O4</strong> Automated comparison</div>
  <div>Pass rate and p-value reported on every pull request</div>
  <div class="text-center py-1 rounded bg-[#00609c] text-white font-semibold">Achieved</div>
</div>

<div class="mt-12 text-center text-xl text-[#00609c]">The pipeline tells us when a new prompt is better, and when we can't tell yet.</div>

<!--
The whole loop runs end to end. Requests are traced, annotated, judged and compared automatically on every pull request.

Its main limit is the size of the dataset. With only 16 validation cases, the confidence intervals are wide, and we could not tell whether v3 was really better.

So the next step is simple: annotate more cases. Later, the same judge could also score live production traces, which would close the monitoring loop.
-->
