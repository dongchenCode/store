// PostCSS 配置 - 用于移动端 px 转 rem 适配
// Vant 组件库设计稿宽度为 375px，默认 rootValue 为 37.5
module.exports = {
  plugins: {
    'postcss-pxtorem': {
      // 根元素字体大小（设计稿宽度 375px / 10 = 37.5）
      rootValue: 37.5,
      // 需要转换的 CSS 属性，* 表示全部
      propList: ['*'],
      // 排除 Vant 组件库的样式（Vant 已经做了适配）
      exclude: /node_modules\/vant/i,
      // 最小转换像素值，小于等于 1px 的不转换
      minPixelValue: 1,
      // 转换精度，保留 5 位小数
      unitPrecision: 5,
      // 不转换的选择器
      selectorBlackList: ['.norem']
    }
  }
}
