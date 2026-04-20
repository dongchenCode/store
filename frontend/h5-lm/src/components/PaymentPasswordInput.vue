<template>
  <van-action-sheet
    v-model:show="visible"
    :closeable="false"
    :close-on-click-overlay="false"
    @close="handleClose"
  >
    <div class="payment-password">
      <!-- 标题 -->
      <div class="payment-header">
        <div class="payment-title">请输入支付密码</div>
        <div class="payment-amount">¥{{ amount }}</div>
      </div>
      
      <!-- 密码输入框 -->
      <div class="password-section">
        <van-password-input
          :value="password"
          :focused="true"
          :gutter="8"
        />
        <div class="password-hint">请输入6位数字支付密码</div>
      </div>
      
      <!-- 数字键盘 -->
      <van-number-keyboard
        :model-value="password"
        :show="true"
        :maxlength="6"
        :hide-on-click-outside="false"
        extra-key=""
        @input="handleInput"
        @delete="handleDelete"
      >
        <template #extra-key>
          <span class="cancel-text" @click="handleCancel">取消</span>
        </template>
      </van-number-keyboard>
    </div>
  </van-action-sheet>
</template>

<script setup lang="ts">
import { ref, watch, computed } from 'vue'

const props = defineProps<{
  show: boolean
  amount: string | number
}>()

const emit = defineEmits<{
  'update:show': [value: boolean]
  'confirm': [password: string]
  'cancel': []
}>()

const password = ref('')

const visible = computed({
  get: () => props.show,
  set: (val) => emit('update:show', val)
})

// 处理键盘输入
const handleInput = (key: string) => {
  if (password.value.length < 6) {
    password.value += key
  }
}

// 处理删除
const handleDelete = () => {
  password.value = password.value.slice(0, -1)
}

// 监听密码输入完成
watch(password, (newVal) => {
  if (newVal.length === 6) {
    emit('confirm', newVal)
    // 重置密码
    setTimeout(() => {
      password.value = ''
    }, 100)
  }
})

// 关闭弹窗
const handleClose = () => {
  password.value = ''
  emit('cancel')
  emit('update:show', false)
}

// 取消按钮点击
const handleCancel = () => {
  handleClose()
}

// 当弹窗打开时重置密码
watch(() => props.show, (newVal) => {
  if (newVal) {
    password.value = ''
  }
})
</script>

<style lang="scss" scoped>
.payment-password {
  background: #fff;
  
  .payment-header {
    padding: 20px 16px;
    text-align: center;
    border-bottom: 1px solid #f5f5f5;
    
    .payment-title {
      font-size: 16px;
      font-weight: 500;
      color: #323233;
      margin-bottom: 12px;
    }
    
    .payment-amount {
      font-size: 30px;
      font-weight: 600;
      color: #323233;
    }
  }
  
  .password-section {
    padding: 24px 32px 16px;
    
    .password-hint {
      text-align: center;
      font-size: 12px;
      color: #969799;
      margin-top: 12px;
    }
  }
  
  :deep(.van-password-input) {
    margin: 0 auto;
    
    .van-password-input__security {
      height: 50px;
      
      li {
        flex: 1;
        height: 50px;
        background: #fff;
        border: 1px solid #ebedf0;
        border-radius: 8px;
        
        i {
          width: 10px;
          height: 10px;
          background: #323233;
          border-radius: 50%;
        }
      }
    }
  }
  
  :deep(.van-number-keyboard) {
    position: relative;
    
    .van-number-keyboard__header {
      display: none;
    }
    
    .cancel-text {
      font-size: 16px;
      color: #323233;
    }
  }
}
</style>
