<template>
  <div class="description-editor">
    <div class="editor-toolbar mb-2">
      <v-btn
        size="small"
        variant="outlined"
        prepend-icon="mdi-image-plus"
        :loading="uploading"
        @click="selectImages"
      >
        插入图片
      </v-btn>
      <span class="text-caption text-grey ml-2">支持批量上传，每张图片最大2MB</span>
    </div>

    <v-textarea
      ref="textareaRef"
      v-model="localValue"
      :label="label"
      :placeholder="placeholder"
      :rows="rows"
      :rules="rules"
      auto-grow
      autocomplete="off"
      @update:model-value="handleInput"
    />

    <!-- 已上传的图片预览 -->
    <div v-if="imageUrls.length > 0" class="image-preview-list mt-3">
      <div class="text-subtitle-2 mb-2">已上传的图片：</div>
      <div class="d-flex flex-wrap gap-2">
        <div
          v-for="(url, index) in imageUrls"
          :key="index"
          class="preview-item"
        >
          <v-img :src="getPreviewUrl(url)" width="80" height="80" cover class="rounded" />
          <v-btn
            icon
            size="x-small"
            color="error"
            class="delete-btn"
            @click="removeImage(url)"
          >
            <v-icon size="14">mdi-close</v-icon>
          </v-btn>
        </div>
      </div>
    </div>

    <!-- 上传进度 -->
    <div v-if="uploadProgress.length > 0" class="upload-progress mt-3">
      <div
        v-for="(progress, index) in uploadProgress"
        :key="index"
        class="d-flex align-center mb-1"
      >
        <span class="text-caption mr-2">{{ progress.name }}</span>
        <v-progress-linear
          :model-value="progress.percent"
          height="4"
          class="flex-grow-1"
        />
        <span class="text-caption ml-2">{{ progress.percent }}%</span>
      </div>
    </div>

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
import { ref, computed, watch } from 'vue'
import { uploadFiles, getImageUrl, validateFileSize, validateFileType } from '@/utils/qiniu'

interface Props {
  modelValue: string
  label?: string
  placeholder?: string
  rows?: number
  rules?: ((v: string) => boolean | string)[]
}

interface Emits {
  (e: 'update:modelValue', value: string): void
}

const props = withDefaults(defineProps<Props>(), {
  label: '商品描述',
  placeholder: '请输入商品描述，可以插入图片',
  rows: 6,
  rules: () => [],
})

const emit = defineEmits<Emits>()

const fileInput = ref<HTMLInputElement>()
const textareaRef = ref()
const localValue = ref(props.modelValue)
const uploading = ref(false)
const uploadProgress = ref<{ name: string; percent: number }[]>([])
const error = ref('')

// 监听外部值变化
watch(
  () => props.modelValue,
  (val) => {
    if (val !== localValue.value) {
      localValue.value = val
    }
  }
)

// 提取描述中的图片URL（只匹配 Markdown 图片语法）
const imageUrls = computed(() => {
  const urls: string[] = []
  // 只匹配 Markdown 图片语法 ![alt](url)
  const mdRegex = /!\[[^\]]*\]\(([^)]+)\)/g

  let match
  while ((match = mdRegex.exec(localValue.value)) !== null) {
    const url = match[1].trim()
    if (url && !urls.includes(url)) {
      urls.push(url)
    }
  }

  return urls
})

const getPreviewUrl = (url: string) => {
  // 去掉查询参数，提取路径部分作为 key
  const baseUrl = url.split('?')[0]
  try {
    const urlObj = new URL(baseUrl)
    const key = urlObj.pathname.slice(1) // 去掉开头的 /
    return getImageUrl(key, 'thumbnail')
  } catch {
    // 如果不是有效 URL，直接返回
    return getImageUrl(baseUrl, 'thumbnail')
  }
}

const handleInput = (value: string) => {
  emit('update:modelValue', value)
}

const selectImages = () => {
  fileInput.value?.click()
}

const handleFileSelect = async (e: Event) => {
  const target = e.target as HTMLInputElement
  const files = Array.from(target.files || [])
  target.value = ''

  if (files.length === 0) return

  // 验证文件
  const invalidSize = files.filter((f) => !validateFileSize(f))
  if (invalidSize.length > 0) {
    error.value = `以下文件超过2MB: ${invalidSize.map((f) => f.name).join(', ')}`
    return
  }

  const invalidType = files.filter((f) => !validateFileType(f))
  if (invalidType.length > 0) {
    error.value = `以下文件格式不支持: ${invalidType.map((f) => f.name).join(', ')}`
    return
  }

  error.value = ''
  uploading.value = true
  uploadProgress.value = files.map((f) => ({ name: f.name, percent: 0 }))

  try {
    const results = await uploadFiles(files, {
      onProgress: (index, progress) => {
        if (uploadProgress.value[index]) {
          uploadProgress.value[index].percent = progress.percent
        }
      },
    })

    // 在光标位置插入图片 Markdown
    const imageMarkdown = results.map((r) => `![商品图片](${r.url})`).join('\n')
    
    // 获取当前光标位置并插入
    const textarea = textareaRef.value?.$el?.querySelector('textarea')
    if (textarea) {
      const start = textarea.selectionStart || localValue.value.length
      const before = localValue.value.substring(0, start)
      const after = localValue.value.substring(start)
      const separator = before.length > 0 && !before.endsWith('\n') ? '\n' : ''
      localValue.value = before + separator + imageMarkdown + '\n' + after
    } else {
      // 直接追加到末尾
      const separator = localValue.value.length > 0 ? '\n' : ''
      localValue.value = localValue.value + separator + imageMarkdown
    }

    emit('update:modelValue', localValue.value)
    uploadProgress.value = []
  } catch (err: any) {
    error.value = err.message || '上传失败'
  } finally {
    uploading.value = false
    uploadProgress.value = []
  }
}

const removeImage = (url: string) => {
  // 从描述中移除对应的图片 Markdown
  // 转义 URL 中的特殊正则字符
  const escapedUrl = url.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
  // 匹配完整的 Markdown 图片语法 ![任意文本](url)，包括可能的换行符
  const mdRegex = new RegExp(`!\\[[^\\]]*\\]\\(${escapedUrl}\\)\\n?`, 'g')

  localValue.value = localValue.value.replace(mdRegex, '').trim()
  emit('update:modelValue', localValue.value)
}
</script>

<style scoped>
.description-editor {
  width: 100%;
}

.preview-item {
  position: relative;
}

.delete-btn {
  position: absolute;
  top: -8px;
  right: -8px;
}

.gap-2 {
  gap: 8px;
}
</style>
