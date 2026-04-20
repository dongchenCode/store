<template>
  <van-nav-bar
    :title="title"
    :left-arrow="showBack"
    :fixed="fixed"
    :placeholder="placeholder"
    :safe-area-inset-top="safeAreaInsetTop"
    @click-left="onClickLeft"
  >
    <template v-if="$slots.left" #left>
      <slot name="left" />
    </template>
    <template v-if="$slots.right" #right>
      <slot name="right" />
    </template>
  </van-nav-bar>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'

interface Props {
  /** 自定义标题，不传则使用路由 meta.title */
  title?: string
  /** 是否显示返回按钮 */
  showBack?: boolean
  /** 是否固定在顶部 */
  fixed?: boolean
  /** 固定时是否生成占位元素 */
  placeholder?: boolean
  /** 是否开启顶部安全区适配 */
  safeAreaInsetTop?: boolean
  /** 自定义返回行为 */
  customBack?: () => void
}

const props = withDefaults(defineProps<Props>(), {
  title: undefined,
  showBack: true,
  fixed: true,
  placeholder: true,
  safeAreaInsetTop: true,
  customBack: undefined,
})

const route = useRoute()
const router = useRouter()

// 如果没有传入 title，则使用路由的 meta.title
const title = computed(() => {
  return props.title ?? (route.meta.title as string) ?? ''
})

// 点击左侧返回按钮
const onClickLeft = () => {
  if (props.customBack) {
    props.customBack()
  } else {
	// 先判断是否在小程序环境
	if (window.wx && window.wx.miniProgram) {
	  window.wx.miniProgram.navigateBack({
	    delta: 1,
	    success: function() {
	      console.log('成功返回小程序');
	    },
	    fail: function(err: any) {
	      console.error('返回失败:', err);
	    }
	  });
	} else {
	  // 如果有历史记录则返回，否则回到首页
	  if (window.history.length > 1) {
	    router.back()
	  } else {
	    router.push('/')
	  }
	}
  }
}

</script>

<style scoped>
:deep(.van-nav-bar) {
  --van-nav-bar-background: #fff;
  --van-nav-bar-title-text-color: #323233;
  --van-nav-bar-icon-color: #323233;
}
</style>
