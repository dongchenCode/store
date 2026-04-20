<template>
  <div class="image-uploader">
    <div class="image-list">
      <!-- 已上传的图片 -->
      <div
        v-for="(image, index) in modelValue"
        :key="image"
        class="image-item"
        :class="{ dragging: dragIndex === index }"
        draggable="true"
        @dragstart="handleDragStart(index)"
        @dragover.prevent="handleDragOver(index)"
        @dragend="handleDragEnd"
      >
        <v-img :src="getPreviewUrl(image)" contain class="image-preview bg-grey-lighten-3" />
        <div class="image-overlay">
          <v-btn
            icon
            size="x-small"
            color="white"
            variant="text"
            @click="previewImage(image)"
          >
            <v-icon>mdi-eye</v-icon>
          </v-btn>
          <v-btn
            icon
            size="x-small"
            color="white"
            variant="text"
            @click="removeImage(index)"
          >
            <v-icon>mdi-delete</v-icon>
          </v-btn>
        </div>
        <div v-if="index === 0 && showBadge" class="image-badge">主图</div>
      </div>

      <!-- 上传中的图片 -->
      <div
        v-for="(upload, index) in uploading"
        :key="`uploading-${index}`"
        class="image-item uploading"
      >
        <v-progress-circular
          :model-value="upload.percent"
          :size="48"
          :width="4"
          color="primary"
        >
          {{ upload.percent }}%
        </v-progress-circular>
        <div class="upload-filename text-caption text-truncate">
          {{ upload.name }}
        </div>
      </div>

      <!-- 上传按钮 -->
      <div
        v-if="!maxCount || modelValue.length < maxCount"
        class="image-item upload-btn"
        @click="selectFiles"
      >
        <v-icon size="32" color="grey">mdi-plus</v-icon>
        <div class="text-caption text-grey mt-1">上传图片</div>
        <div class="text-caption text-grey">最大2MB</div>
      </div>
    </div>

    <!-- 提示信息 -->
    <div v-if="hint" class="text-caption text-grey mt-2">{{ hint }}</div>

    <!-- 错误信息 -->
    <div v-if="error" class="text-caption text-error mt-2">{{ error }}</div>

    <!-- 图片预览对话框 -->
    <v-dialog v-model="previewDialog" max-width="800">
      <v-card>
        <v-img :src="previewUrl" max-height="600" contain />
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="previewDialog = false">关闭</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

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
import { ref } from 'vue'
import { uploadFiles, getImageUrl, validateFileSize, validateFileType, type UploadProgress, type UploadResult } from '@/utils/qiniu'

interface Props {
  modelValue: string[]
  maxCount?: number
  hint?: string
  showBadge?: boolean
}

interface Emits {
  (e: 'update:modelValue', value: string[]): void
}

const props = withDefaults(defineProps<Props>(), {
  maxCount: 9,
  hint: '',
  showBadge: true,
})

const emit = defineEmits<Emits>()

const fileInput = ref<HTMLInputElement>()
const uploading = ref<{ name: string; percent: number }[]>([])
const error = ref('')
const previewDialog = ref(false)
const previewUrl = ref('')

// 拖拽相关
const dragIndex = ref<number | null>(null)
const dragOverIndex = ref<number | null>(null)

const getPreviewUrl = (url: string) => {
  // 如果已经是完整 URL，提取 key 后使用缩略图样式
  if (url.startsWith('http')) {
    // 去掉查询参数，提取路径部分作为 key
    const baseUrl = url.split('?')[0]
    // 从 URL 中提取 key（去掉 host 部分）
    const urlObj = new URL(baseUrl)
    const key = urlObj.pathname.slice(1) // 去掉开头的 /
    return getImageUrl(key, 'thumbnail')
  }
  return getImageUrl(url, 'thumbnail')
}

const selectFiles = () => {
  fileInput.value?.click()
}

const handleFileSelect = async (e: Event) => {
  const target = e.target as HTMLInputElement
  let files = Array.from(target.files || [])
  target.value = '' // 重置，允许选择相同文件

  if (files.length === 0) return

  // 限制数量
  const remainingSlots = props.maxCount ? props.maxCount - props.modelValue.length : Infinity
  if (files.length > remainingSlots) {
    files = files.slice(0, remainingSlots)
  }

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

  // 初始化上传状态
  uploading.value = files.map((f) => ({ name: f.name, percent: 0 }))

  try {
    const results = await uploadFiles(files, {
      onProgress: (index, progress) => {
        if (uploading.value[index]) {
          uploading.value[index].percent = progress.percent
        }
      },
      onComplete: (index, result) => {
        // 单个完成，添加到列表
        const newImages = [...props.modelValue, result.url]
        emit('update:modelValue', newImages)
      },
      onError: (index, err) => {
        console.error(`上传失败: ${files[index].name}`, err)
      },
    })

    uploading.value = []
  } catch (err: any) {
    error.value = err.message || '上传失败'
    uploading.value = []
  }
}

const removeImage = (index: number) => {
  const newImages = [...props.modelValue]
  newImages.splice(index, 1)
  emit('update:modelValue', newImages)
}

const previewImage = (url: string) => {
  // 使用原图预览
  if (url.startsWith('http')) {
    const baseUrl = url.split('?')[0]
    previewUrl.value = baseUrl
  } else {
    previewUrl.value = getImageUrl(url, 'original')
  }
  previewDialog.value = true
}

// 拖拽排序
const handleDragStart = (index: number) => {
  dragIndex.value = index
}

const handleDragOver = (index: number) => {
  if (dragIndex.value === null || dragIndex.value === index) return

  const newImages = [...props.modelValue]
  const [removed] = newImages.splice(dragIndex.value, 1)
  newImages.splice(index, 0, removed)
  emit('update:modelValue', newImages)
  dragIndex.value = index
}

const handleDragEnd = () => {
  dragIndex.value = null
  dragOverIndex.value = null
}
</script>

<style scoped>
.image-uploader {
  width: 100%;
}

.image-list {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
}

.image-item {
  position: relative;
  width: 100px;
  height: 100px;
  border-radius: 8px;
  overflow: hidden;
  cursor: pointer;
  background: #f5f5f5;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
}

.image-item.dragging {
  opacity: 0.5;
}

.image-preview {
  width: 100%;
  height: 100%;
}

.image-overlay {
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: rgba(0, 0, 0, 0.5);
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  opacity: 0;
  transition: opacity 0.2s;
}

.image-item:hover .image-overlay {
  opacity: 1;
}

.image-badge {
  position: absolute;
  top: 0;
  left: 0;
  background: #1976d2;
  color: white;
  font-size: 10px;
  padding: 2px 6px;
  border-radius: 0 0 8px 0;
}

.upload-btn {
  border: 2px dashed #ccc;
  background: transparent;
  transition: border-color 0.2s, background 0.2s;
}

.upload-btn:hover {
  border-color: #1976d2;
  background: #e3f2fd;
}

.uploading {
  background: #f5f5f5;
}

.upload-filename {
  position: absolute;
  bottom: 4px;
  left: 4px;
  right: 4px;
  text-align: center;
}
</style>
