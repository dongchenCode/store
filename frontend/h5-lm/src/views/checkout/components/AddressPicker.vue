<template>
  <van-popup v-model:show="visible" position="bottom" round safe-area-inset-bottom>
    <div class="address-picker">
      <div class="picker-header">
        <span>选择收货地址</span>
        <van-icon name="cross" @click="close" />
      </div>
      <div class="address-list">
        <div
          v-for="addr in addresses"
          :key="addr.id"
          class="address-item"
          :class="{ active: selectedId === addr.id }"
          @click="select(addr)"
        >
          <div class="address-content">
            <div class="address-header">
              <span class="name">{{ addr.name }}</span>
              <span class="phone">{{ addr.phone }}</span>
              <van-tag v-if="addr.is_default" type="primary" size="medium">默认</van-tag>
            </div>
            <div class="address-detail">
              {{ addr.province }}{{ addr.city }}{{ addr.district }}{{ addr.detail }}
            </div>
          </div>
          <van-icon v-if="selectedId === addr.id" name="success" color="var(--primary-color)" />
        </div>
        <van-empty v-if="addresses.length === 0" description="暂无收货地址">
          <van-button type="primary" size="small" @click="goAdd">新增地址</van-button>
        </van-empty>
      </div>
      <div v-if="addresses.length > 0" class="picker-footer">
        <van-button block type="primary" plain @click="goAdd">新增收货地址</van-button>
      </div>
    </div>
  </van-popup>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRouter } from 'vue-router'

export interface Address {
  id: number | string
  name: string
  phone: string
  province: string
  city: string
  district: string
  detail: string
  is_default?: boolean
}

interface Props {
  modelValue: boolean
  addresses: Address[]
  selectedId?: number | string | null
}

const props = defineProps<Props>()
const emit = defineEmits<{
  'update:modelValue': [value: boolean]
  'select': [address: Address]
}>()

const router = useRouter()

const visible = computed({
  get: () => props.modelValue,
  set: (value) => emit('update:modelValue', value)
})

const close = () => {
  visible.value = false
}

const select = (addr: Address) => {
  emit('select', addr)
  close()
}

const goAdd = () => {
  close()
  router.push({ name: 'address-edit' })
}
</script>

<style scoped lang="scss">
.address-picker {
  max-height: 70vh;
  display: flex;
  flex-direction: column;

  .picker-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 16px;
    font-size: 16px;
    font-weight: 500;
    border-bottom: 1px solid var(--border-color);

    .van-icon {
      font-size: 20px;
      color: var(--text-color-secondary);
    }
  }

  .address-list {
    flex: 1;
    overflow-y: auto;
    padding: 12px;
  }

  .address-item {
    display: flex;
    align-items: center;
    padding: 12px;
    border-radius: 8px;
    margin-bottom: 8px;
    border: 1px solid var(--border-color);

    &.active {
      border-color: var(--primary-color);
      background-color: rgba(var(--primary-color-rgb), 0.05);
    }

    .address-content {
      flex: 1;
      min-width: 0;

      .address-header {
        display: flex;
        align-items: center;
        gap: 8px;
        margin-bottom: 4px;

        .name {
          font-size: 14px;
          font-weight: 500;
        }

        .phone {
          color: var(--text-color-secondary);
          font-size: 13px;
        }
      }

      .address-detail {
        font-size: 13px;
        color: var(--text-color);
        line-height: 1.4;
      }
    }

    > .van-icon {
      flex-shrink: 0;
      font-size: 20px;
      margin-left: 12px;
    }
  }

  .picker-footer {
    padding: 12px 16px;
    border-top: 1px solid var(--border-color);
  }
}
</style>
