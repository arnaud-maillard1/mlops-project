<script setup>
import { ref, watchEffect } from 'vue'
import svg from '../images/ci-workflow.drawio.svg?raw'

// Diagram cells revealed at each click, using their draw.io ids
const steps = [
  ['gh', 'pr', 'c', 'a1'],
  ['ko', 'a4', 'ok', 'a3'],
  ['me', 'a2', 'e1', 'a5', 'e2'],
  ['e3', 'a6'],
  ['h', 'a7'],
]

const props = defineProps({ step: { type: Number, default: 0 } })
const root = ref()

watchEffect(() => {
  if (!root.value) return
  steps.forEach((ids, i) => ids.forEach((id) => {
    const el = root.value.querySelector(`[data-cell-id="${id}"]`)
    if (el) el.style.opacity = i <= props.step ? '1' : '0'
  }))
}, { flush: 'post' })
</script>

<template>
  <div ref="root" class="ci-workflow" v-html="svg" />
</template>

<style>
.ci-workflow svg {
  width: 100%;
  height: auto;
}
.ci-workflow [data-cell-id] {
  transition: opacity 0.5s ease;
}
</style>
