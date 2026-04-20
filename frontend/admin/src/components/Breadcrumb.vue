<template>
  <v-breadcrumbs :items="items" class="px-0 py-2">
    <template #divider>
      <v-icon size="14">mdi-chevron-right</v-icon>
    </template>
    <template #item="{ item }">
      <v-breadcrumbs-item
        :to="item.to"
        :disabled="item.disabled"
        class="text-body-2"
        :class="{ 'text-grey': item.disabled, 'breadcrumb-link': !item.disabled }"
      >
        {{ item.title }}
      </v-breadcrumbs-item>
    </template>
  </v-breadcrumbs>
</template>

<script setup lang="ts">
export interface BreadcrumbItem {
  title: string
  to?: string | { name: string; params?: Record<string, string | number> }
  disabled?: boolean
}

defineProps<{
  items: BreadcrumbItem[]
}>()
</script>

<style scoped>
.breadcrumb-link {
  color: #6b7280;
  text-decoration: none;
}
.breadcrumb-link:hover {
  color: #1a1a1a;
  text-decoration: underline;
}
</style>
