<template>
  <div class="discover-page">
    <!-- 顶部标题 -->
    <div class="page-header">
      <div class="header-title">发现</div>
    </div>

    <!-- 可滚动内容区域 -->
    <div class="scroll-content">
      <!-- 加载状态 -->
      <div v-if="loading && venues.length === 0" class="page-loading">
        <van-loading type="spinner" />
      </div>

      <template v-else>
        <!-- 会场列表 -->
        <div class="venue-list">
          <div
            v-for="venue in venues"
            :key="venue.venue_no"
            class="venue-card"
            @click="goVenue(venue)"
          >
            <van-image
              v-if="venue.cover_images && venue.cover_images.length > 0"
              :src="venue.cover_images[0]"
              fit="cover"
              class="venue-cover"
            >
              <template #error>
                <div class="image-placeholder">
                  <van-icon name="photo-o" />
                </div>
              </template>
            </van-image>
            <div v-else class="image-placeholder">
              <van-icon name="photo-o" />
            </div>
            <div class="venue-info">
              <div class="venue-name">{{ venue.name }}</div>
              <div v-if="venue.title" class="venue-title">{{ venue.title }}</div>
              <div v-if="venue.description" class="venue-desc text-ellipsis-2">{{ venue.description }}</div>
              <!-- 折扣信息 -->
              <van-tag v-if="venue.discount" type="danger" size="medium" class="discount-tag">
                {{ venue.discount.description }}
              </van-tag>
            </div>
          </div>
        </div>

        <!-- 空状态 -->
        <van-empty v-if="!loading && venues.length === 0" description="暂无会场" />
      </template>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import venueApi from '@/api/venue'

const router = useRouter()

const loading = ref(true)
const venues = ref<any[]>([])

// 加载会场列表
const loadVenues = async () => {
  try {
    const response = await venueApi.list()
    if (response.data.success) {
      venues.value = response.data.data.venues || []
    }
  } catch (error) {
    console.error('加载会场失败:', error)
  } finally {
    loading.value = false
  }
}

// 跳转会场详情
const goVenue = (venue: any) => {
  router.push({ name: 'venue-products', params: { id: venue.venue_no } })
}

onMounted(() => {
  loadVenues()
})
</script>

<style scoped lang="scss">
.discover-page {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  background-color: var(--background-color);
}

.page-header {
  padding: 16px;
  background-color: #fff;
  border-bottom: 1px solid var(--border-color);

  .header-title {
    font-size: 20px;
    font-weight: 600;
    color: var(--text-color);
  }
}

.scroll-content {
  flex: 1;
  overflow-y: auto;
  -webkit-overflow-scrolling: touch;
  padding: 12px;
}

.page-loading {
  display: flex;
  justify-content: center;
  align-items: center;
  min-height: 200px;
}

.venue-list {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.venue-card {
  background-color: #fff;
  border-radius: 12px;
  overflow: hidden;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);

  .venue-cover {
    width: 100%;
    height: 140px;
  }

  .venue-info {
    padding: 12px 16px 16px;

    .venue-name {
      font-size: 16px;
      font-weight: 600;
      color: var(--text-color);
      margin-bottom: 4px;
    }

    .venue-title {
      font-size: 14px;
      color: var(--text-color);
      margin-bottom: 4px;
    }

    .venue-desc {
      font-size: 13px;
      color: var(--text-color-secondary);
      line-height: 1.5;
      margin-bottom: 8px;
    }

    .discount-tag {
      margin-top: 4px;
    }
  }
}

.image-placeholder {
  width: 100%;
  height: 140px;
  display: flex;
  align-items: center;
  justify-content: center;
  background-color: #f5f5f5;

  .van-icon {
    font-size: 40px;
    color: #c8c9cc;
  }
}

.text-ellipsis-2 {
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}
</style>
