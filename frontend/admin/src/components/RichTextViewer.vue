<template>
  <div class="rich-content" v-html="sanitizedContent"></div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import DOMPurify from 'dompurify'

interface Props {
  content: string
}

const props = defineProps<Props>()

// 使用 DOMPurify 安全清理 HTML 内容
const sanitizedContent = computed(() => {
  if (!props.content) return ''
  
  return DOMPurify.sanitize(props.content, {
    ALLOWED_TAGS: ['p', 'br', 'strong', 'em', 'u', 's', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 
                   'ul', 'ol', 'li', 'blockquote', 'a', 'img', 'table', 'thead', 'tbody', 
                   'tr', 'th', 'td', 'div', 'span', 'pre', 'code'],
    ALLOWED_ATTR: ['href', 'src', 'alt', 'title', 'class', 'style', 'target', 'width', 'height'],
    ALLOW_DATA_ATTR: false
  })
})
</script>

<style scoped>
.rich-content {
  line-height: 1.8;
  word-wrap: break-word;
}

.rich-content :deep(p) {
  margin-bottom: 1em;
}

.rich-content :deep(h1),
.rich-content :deep(h2),
.rich-content :deep(h3) {
  margin-top: 1.5em;
  margin-bottom: 0.5em;
  font-weight: 600;
}

.rich-content :deep(h1) {
  font-size: 1.5em;
}

.rich-content :deep(h2) {
  font-size: 1.3em;
}

.rich-content :deep(h3) {
  font-size: 1.1em;
}

.rich-content :deep(ul),
.rich-content :deep(ol) {
  padding-left: 2em;
  margin-bottom: 1em;
}

.rich-content :deep(li) {
  margin-bottom: 0.3em;
}

.rich-content :deep(img) {
  max-width: 100%;
  height: auto;
  border-radius: 4px;
  margin: 0.5em 0;
}

.rich-content :deep(a) {
  color: #1976d2;
  text-decoration: none;
}

.rich-content :deep(a:hover) {
  text-decoration: underline;
}

.rich-content :deep(blockquote) {
  border-left: 4px solid #e0e0e0;
  padding-left: 1em;
  margin: 1em 0;
  color: #666;
}

.rich-content :deep(strong),
.rich-content :deep(b) {
  font-weight: 600;
}

.rich-content :deep(em),
.rich-content :deep(i) {
  font-style: italic;
}

.rich-content :deep(u) {
  text-decoration: underline;
}

.rich-content :deep(s),
.rich-content :deep(strike) {
  text-decoration: line-through;
}
</style>
