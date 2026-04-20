<template>
  <div class="tree-node">
    <div class="node-content" :style="{ paddingLeft: `${(node.level - 1) * 24}px` }">
      <!-- 展开/折叠按钮 -->
      <v-btn
        v-if="node.children && node.children.length > 0"
        icon
        variant="text"
        size="x-small"
        class="expand-btn"
        @click="expanded = !expanded"
      >
        <v-icon size="16">
          {{ expanded ? 'mdi-chevron-down' : 'mdi-chevron-right' }}
        </v-icon>
      </v-btn>
      <div v-else class="expand-placeholder" />

      <!-- 分类信息 -->
      <div class="node-info flex-grow-1">
        <div class="d-flex align-center gap-3">
          <span class="font-weight-medium">{{ node.name }}</span>
          <span class="text-caption text-grey ml-1">{{ node.path }}</span>
          <v-chip
            v-if="node.products_count > 0"
            size="x-small"
            color="primary"
            variant="tonal"
            class="ml-3"
          >
            {{ node.products_count }} 商品
          </v-chip>
          <v-chip
            v-if="node.status === 'inactive'"
            size="x-small"
            color="warning"
            variant="tonal"
            class="ml-1"
          >
            已禁用
          </v-chip>
        </div>
      </div>

      <!-- 操作按钮 -->
      <div class="node-actions d-flex align-center gap-2">
        <!-- 排序值 -->
        <div class="sort-order-input d-flex align-center">
          <span class="text-caption text-grey mr-1">排序:</span>
          <v-text-field
            v-model.number="localSortOrder"
            type="number"
            density="compact"
            variant="outlined"
            hide-details
            style="width: 60px"
            @blur="updateSortOrder"
            @keyup.enter="updateSortOrder"
          />
        </div>

        <!-- 编辑按钮 -->
        <v-btn
          icon
          variant="text"
          size="small"
          @click="$emit('edit', node)"
        >
          <v-icon size="18">mdi-pencil</v-icon>
          <v-tooltip activator="parent" location="top">编辑</v-tooltip>
        </v-btn>

        <!-- 删除按钮 -->
        <v-btn
          icon
          variant="text"
          size="small"
          color="error"
          @click="$emit('delete', node)"
        >
          <v-icon size="18">mdi-delete</v-icon>
          <v-tooltip activator="parent" location="top">删除</v-tooltip>
        </v-btn>
      </div>
    </div>

    <!-- 子节点 -->
    <div v-if="expanded && node.children && node.children.length > 0" class="children">
      <CategoryTreeNode
        v-for="child in node.children"
        :key="child.id"
        :node="child"
        @edit="$emit('edit', $event)"
        @delete="$emit('delete', $event)"
        @update-sort="$emit('update-sort', $event)"
      />
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, watch } from 'vue'
import type { Category } from '@/api/categories'

interface TreeNode extends Category {
  children?: TreeNode[]
}

const props = defineProps<{
  node: TreeNode
}>()

const emit = defineEmits<{
  edit: [node: TreeNode]
  delete: [node: TreeNode]
  'update-sort': [payload: { node: TreeNode; sortOrder: number }]
}>()

const expanded = ref(true)
const localSortOrder = ref(props.node.sort_order)

// 监听 node 变化，更新本地排序值
watch(() => props.node.sort_order, (newVal) => {
  localSortOrder.value = newVal
})

const updateSortOrder = () => {
  if (localSortOrder.value !== props.node.sort_order) {
    emit('update-sort', { node: props.node, sortOrder: localSortOrder.value })
  }
}
</script>

<style scoped>
.tree-node {
  margin: 2px 0;
}

.node-content {
  display: flex;
  align-items: center;
  padding: 8px 12px;
  border-radius: 6px;
  transition: background-color 0.2s;
  min-height: 48px;
}

.node-content:hover {
  background-color: rgba(0, 0, 0, 0.04);
}

.node-content:hover .node-actions {
  opacity: 1;
}

.expand-btn {
  margin-right: 4px;
}

.expand-placeholder {
  width: 28px;
  height: 28px;
  margin-right: 4px;
}

.node-info {
  min-width: 0;
}

.node-actions {
  opacity: 0;
  transition: opacity 0.2s;
  margin-left: auto;
}

.children {
  margin-left: 0;
}
</style>
