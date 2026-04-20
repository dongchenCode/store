<template>
  <div class="address-edit-page">
    <!-- 可滚动内容区域 -->
    <div class="scroll-content">
      <van-form @submit="onSubmit">
      <!-- 收货人 -->
      <van-cell-group inset>
        <van-field
          v-model="form.name"
          name="name"
          label="收货人"
          placeholder="请输入收货人姓名"
          :rules="[{ required: true, message: '请填写收货人' }]"
        />
        <van-field
          v-model="form.phone"
          name="phone"
          label="手机号"
          type="tel"
          placeholder="请输入手机号"
          :rules="[
            { required: true, message: '请填写手机号' },
            { pattern: /^1[3-9]\d{9}$/, message: '手机号格式不正确' },
          ]"
        />
      </van-cell-group>

      <!-- 地区选择 -->
      <van-cell-group inset style="margin-top: 12px">
        <van-field
          v-model="areaText"
          is-link
          readonly
          label="所在地区"
          placeholder="请选择地区"
          @click="showAreaPopup = true"
          :rules="[{ required: true, message: '请选择地区' }]"
        />
        <van-field
          v-model="form.detail"
          name="detail"
          label="详细地址"
          type="textarea"
          placeholder="请输入详细地址"
          rows="2"
          autosize
          :rules="[{ required: true, message: '请填写详细地址' }]"
        />
      </van-cell-group>

      <!-- 设为默认 -->
      <van-cell-group inset style="margin-top: 12px">
        <van-cell center title="设为默认地址">
          <template #right-icon>
            <van-switch v-model="form.is_default" />
          </template>
        </van-cell>
      </van-cell-group>

      <!-- 提交按钮 -->
      <div class="submit-section">
        <van-button round block type="primary" native-type="submit" :loading="submitting">
          保存
        </van-button>
      </div>

      <!-- 删除按钮 -->
      <div v-if="isEdit" class="delete-section">
        <van-button round block plain type="danger" @click="onDelete" :loading="deleting">
          删除地址
        </van-button>
      </div>
      </van-form>
    </div>

    <!-- 地区选择弹窗 -->
    <van-popup v-model:show="showAreaPopup" position="bottom" round safe-area-inset-bottom>
      <van-area
        :area-list="areaList"
        :value="areaCode"
        title="选择地区"
        @confirm="onAreaConfirm"
        @cancel="showAreaPopup = false"
      />
    </van-popup>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { showSuccessToast, showConfirmDialog } from 'vant'
import addressApi from '@/api/address'
import { areaList } from '@vant/area-data'

const route = useRoute()
const router = useRouter()

const addressId = computed(() => route.params.id as string | undefined)
const isEdit = computed(() => !!addressId.value)

const submitting = ref(false)
const deleting = ref(false)
const showAreaPopup = ref(false)
const areaCode = ref('')
const areaText = ref('')

const form = ref({
  name: '',
  phone: '',
  province: '',
  city: '',
  district: '',
  detail: '',
  is_default: false,
})

// 加载地址详情
const loadAddress = async () => {
  if (!addressId.value) return
  
  try {
    const response = await addressApi.getDetail(addressId.value)
    if (response.data.success) {
      const addr = response.data.data.address
      form.value = {
        name: addr.name,
        phone: addr.phone,
        province: addr.province,
        city: addr.city,
        district: addr.district,
        detail: addr.detail,
        is_default: addr.is_default,
      }
      areaText.value = `${addr.province} ${addr.city} ${addr.district}`
      // 根据地区名称反查 code (简化处理，实际需要更精确的匹配)
    }
  } catch (error) {
    console.error('加载地址失败:', error)
  }
}

// 地区选择确认
const onAreaConfirm = ({ selectedOptions }: any) => {
  showAreaPopup.value = false
  if (selectedOptions && selectedOptions.length === 3) {
    form.value.province = selectedOptions[0].text
    form.value.city = selectedOptions[1].text
    form.value.district = selectedOptions[2].text
    areaCode.value = selectedOptions[2].value
    areaText.value = selectedOptions.map((item: any) => item.text).join(' ')
  }
}

// 提交表单
const onSubmit = async () => {
  if (!form.value.province || !form.value.city || !form.value.district) {
    return
  }
  
  submitting.value = true
  try {
    const data = {
      address: {
        name: form.value.name,
        phone: form.value.phone,
        province: form.value.province,
        city: form.value.city,
        district: form.value.district,
        detail: form.value.detail,
        is_default: form.value.is_default,
      },
    }
    
    let response
    if (isEdit.value) {
      response = await addressApi.update(addressId.value!, data)
    } else {
      response = await addressApi.create(data)
    }
    
    if (response.data.success) {
      showSuccessToast(isEdit.value ? '修改成功' : '添加成功')
      router.back()
    }
  } catch (error) {
    console.error('保存地址失败:', error)
  } finally {
    submitting.value = false
  }
}

// 删除地址
const onDelete = async () => {
  try {
    await showConfirmDialog({
      title: '确认删除',
      message: '确定要删除这个地址吗？',
    })
    
    deleting.value = true
    const response = await addressApi.delete(addressId.value!)
    if (response.data.success) {
      showSuccessToast('删除成功')
      router.back()
    }
  } catch (error) {
    if ((error as Error).message !== 'cancel') {
      console.error('删除地址失败:', error)
    }
  } finally {
    deleting.value = false
  }
}

// 返回
const goBack = () => {
  router.back()
}

onMounted(() => {
  if (isEdit.value) {
    loadAddress()
  }
})
</script>

<style scoped lang="scss">
.address-edit-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: var(--background-color);
}

.scroll-content {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
  padding: 12px 0;
  padding-bottom: env(safe-area-inset-bottom);
}

.submit-section {
  padding: 24px 16px 12px;
}

.delete-section {
  padding: 0 16px 24px;
}
</style>
