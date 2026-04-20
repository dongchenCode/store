<template>
  <div class="rich-text-editor">
    <QuillEditor
      ref="quillRef"
      v-model:content="content"
      content-type="html"
      :options="editorOptions"
      :style="{ height: height + 'px' }"
      @ready="handleReady"
      @update:content="handleChange"
    />

    <!-- 错误信息 -->
    <div v-if="error" class="text-caption text-error mt-2">{{ error }}</div>

    <!-- 隐藏的文件输入 -->
    <input
      ref="fileInput"
      type="file"
      accept="image/jpeg,image/png,image/gif,image/webp"
      multiple
      style="display: none"
      @change="handleFileSelect"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, watch, onMounted } from 'vue'
import { QuillEditor } from '@vueup/vue-quill'
import '@vueup/vue-quill/dist/vue-quill.snow.css'
import { uploadFiles } from '@/utils/qiniu'

interface Props {
  modelValue: string
  placeholder?: string
  height?: number
}

interface Emits {
  (e: 'update:modelValue', value: string): void
}

const props = withDefaults(defineProps<Props>(), {
  placeholder: '请输入商品描述...',
  height: 350,
})

const emit = defineEmits<Emits>()

const quillRef = ref()
const content = ref(props.modelValue)
const error = ref('')
const fileInput = ref<HTMLInputElement>()

// 监听外部值变化
watch(
  () => props.modelValue,
  (val) => {
    if (val !== content.value) {
      content.value = val
    }
  }
)

// Quill 工具栏配置
const editorOptions = {
  placeholder: props.placeholder,
  theme: 'snow',
  modules: {
    toolbar: {
      container: [
        [{ header: [1, 2, 3, false] }],
        ['bold', 'italic', 'underline', 'strike'],
        [{ color: [] }, { background: [] }],
        [{ align: [] }],
        [{ list: 'ordered' }, { list: 'bullet' }],
        ['link', 'image'],
        ['clean'],
      ],
      handlers: {
        image: handleImageClick,
      },
    },
  },
}

// 点击图片按钮
function handleImageClick() {
  fileInput.value?.click()
}

// 处理文件选择
const handleFileSelect = async (e: Event) => {
  const target = e.target as HTMLInputElement
  const files = Array.from(target.files || [])
  target.value = ''

  if (files.length === 0) return

  error.value = ''

  // 过滤有效文件
  const allowedTypes = ['image/jpeg', 'image/png', 'image/gif', 'image/webp']
  const validFiles = files.filter((file) => {
    if (file.size > 2 * 1024 * 1024) {
      error.value = `${file.name} 超过2MB限制`
      return false
    }
    if (!allowedTypes.includes(file.type)) {
      error.value = `${file.name} 格式不支持`
      return false
    }
    return true
  })

  if (validFiles.length === 0) return

  try {
    await uploadImages(validFiles)
  } catch (err: any) {
    error.value = err.message || '上传失败'
  }
}

// 批量上传图片（复用 utils/qiniu 的 uploadFiles，一次 token + 并行上传）
const uploadImages = async (files: File[]) => {
  await uploadFiles(files, {
    onComplete: (_index, result) => {
      // 每张图片上传完成后立即插入编辑器
      const quill = quillRef.value?.getQuill()
      if (quill) {
        const range = quill.getSelection(true)
        quill.insertEmbed(range.index, 'image', result.url)
        quill.setSelection(range.index + 1)
      }
    },
    onError: (_index, err) => {
      error.value = err.message || '上传失败'
    },
  })
}

const handleReady = () => {
  // 编辑器就绪后，拦截粘贴事件中的图片，走上传逻辑而非 base64
  const quill = quillRef.value?.getQuill()
  if (!quill) return

  quill.root.addEventListener('paste', (e: ClipboardEvent) => {
    const clipboardData = e.clipboardData
    if (!clipboardData) return

    const files = Array.from(clipboardData.files).filter((f) =>
      f.type.startsWith('image/')
    )
    if (files.length === 0) return

    // 有图片文件时阻止默认粘贴行为（避免插入 base64）
    e.preventDefault()
    e.stopPropagation()

    // 过滤有效文件
    const allowedTypes = ['image/jpeg', 'image/png', 'image/gif', 'image/webp']
    const validFiles = files.filter((file) => {
      if (file.size > 2 * 1024 * 1024) {
        error.value = `粘贴图片超过2MB限制`
        return false
      }
      if (!allowedTypes.includes(file.type)) {
        error.value = `粘贴图片格式不支持`
        return false
      }
      return true
    })

    if (validFiles.length === 0) return

    // 批量上传：一次获取 token，复用上传所有图片
    uploadImages(validFiles).catch((err: any) => {
      error.value = err.message || '粘贴图片上传失败'
    })
  })
}

const handleChange = () => {
  emit('update:modelValue', content.value)
}

// 暴露方法供父组件调用
defineExpose({
  getQuill: () => quillRef.value?.getQuill(),
  getText: () => quillRef.value?.getQuill()?.getText() || '',
  clear: () => {
    content.value = ''
    emit('update:modelValue', '')
  },
})
</script>

<style scoped>
.rich-text-editor {
  width: 100%;
}

.rich-text-editor :deep(.ql-container) {
  font-size: 14px;
}

.rich-text-editor :deep(.ql-editor) {
  min-height: 200px;
}

.rich-text-editor :deep(.ql-editor img) {
  max-width: 100%;
  height: auto;
}

.rich-text-editor :deep(.ql-toolbar) {
  border-top-left-radius: 4px;
  border-top-right-radius: 4px;
}

.rich-text-editor :deep(.ql-container) {
  border-bottom-left-radius: 4px;
  border-bottom-right-radius: 4px;
}
</style>
