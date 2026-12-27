# 商户推广海报参考

成品对照：`examples/happyballoons.png`  
可复用模板：`template/poster.html`

## 目录

`xituan_agent/html/promo/` 只保留导出图和按店文件夹：

```text
promo/
  export/cake.png
  export/<shop-slug>.png
  <shop-slug>/poster.html
  <shop-slug>/assets/   # 该店商品图 + logo + 微信码
```

不要把 HTML 或 assets 散放在 `promo/` 根目录。删店或换电脑时，复制或删除整个 `<shop-slug>/` 即可。

## 固定骨架

沿用蛋糕竖版海报，不要改这些：

- 画布 `1080×1920`
- 背景：预定浅琥珀、团购浅青、零售浅紫，跟该店经营模式走
- 左上透明底 XITUAN 文字标，右侧紧跟中文 `喜团`（品牌青 `#18C0C8`）
- 右上 `订阅制 · 不抽成 · 完整后台功能`
- 行业标签右侧平台端标识（硬编码，换店不改）：同高圆标，顺序 `H5`、`小程序`、`Android`、`iOS`；图标分别为 HTML5 盾牌、小程序 S 形链接、Android 头标、苹果标；名称在圆右侧；四图标同为 `40px`；H5 盾牌 `translateY(3px)`
- 底部白卡片：微信码、`微信 xituan2024`、`先加微信，发你体验店和后台演示。`；底行左侧 `澳洲本地服务`，右侧黄按钮 `免费陪跑第一场线上活动`（白字）

Happy Balloons 成品文案（商户向，已验收）：

- 标签：`预定 · 气球定制`
- 标题：`气球定制选项和加价写进系统，不用再一条条回微信确认。`
- 副标题：`顾客自己下单，收款进你自己账户。`
- 左说明：`定制选项顾客自己勾`
- 右说明：`预设款式给顾客挑选`

换店时按同样语气重写，不要退回顾客广告句。平台端标识不要重写，直接沿用模板硬编码。

## 模式色

跟 CMS 亮色 badge / 订单模式色。权威：`cms-activity-theme.util.ts`、`badge-style.css`。

**预定 `PREORDER`（amber）** — Happy Balloons 默认

- 主色 `#F59E0B`：标签边、选中选项边、选中 tab 下划线、页脚边
- 实心 `#D97706`：`加入购物车`
- 文字 `#B45309`：标签字、说明、商品名、分区标题、加价
- 浅底 `#FFFBEB`：选中选项、海报顶部渐变

**团购 `OFFER`（cyan）**

- 主色 `#06B6D4`
- 实心 `#0891B2`
- 文字 `#0E7490`
- 浅底 `#ECFEFF`

**零售 `REGULAR`（purple）**

- 主色 `#8B5CF6`：CMS 订单模式边、暗色 purple tag
- 实心 `#7C3AED`：CMS `badge-btn-purple`、订单统计数字
- 文字 `#6D28D9`：CMS `badge-state-purple-fg`
- 浅底 `#FAF5FF`：CMS `badge-state-purple-bg`、亮色 purple tag

Logo 字标保持品牌青 `#18C0C8`。团购 UI 用 `#06B6D4`，不要用字标青。

## 关键尺寸

| 项 | 值 | 说明 |
|---|---|---|
| `.shots` 高度 | `1048px` | 比蛋糕 `920px` 更高，吃掉页脚上方空白 |
| 左右栏 | `1.15fr .85fr` | 右栏更窄，所以必须裁切而不是重排 |
| 右屏 UI 宽 | `136%` | 约等于左屏完整 UI 宽 |
| 页脚顶 | 约 `y=1604` | 展示 UI 底边要停在这之上 |
| 蛋糕 UI 底 | 约 `y=1450` | 本模板应更低，但不能碰到页脚 |

`.shots` 只写 `height` 时，grid 默认 `min-height: auto`，内容会把两块 UI 撑进页脚。必须同时有：

```css
.shots { overflow: hidden; }
.shotcol { min-height: 0; }
.phone { min-height: 0; overflow: hidden; }
.phone.crop { align-items: flex-start; }
.phone.crop .ui { width: 136%; height: 100%; flex: none; }
```

## 左屏内容

按喜团顾客端产品定制页来画，不要按目标店自己的网站皮肤来画。

1. 返回 + 店名
2. `产品定制` | `预设列表`
3. 商品图、中文商品名、基础价格、产品选项摘要
4. `定制选项`：每组名 + `必选`，两列按钮，免费为绿色，加价跟当前模式文字色 `+$xx.xx`
5. `备注（可选）`
6. 金额 `×` 数量
7. `参考图片（可选，最多5张）` + `添加图片`
8. `加入购物车`

Happy Balloons 示例映射：

- 商品：`SKU-101041 6 Latex + 24-Inch Stuffed Bubble Helium Balloon Bouquet`
- 海报中文名：`6个乳胶气球 + 24寸填充波波氦气球花束`
- 主标价：`$59.00`
- 选项：颜色主题 粉色系 / 蓝色系；个性印字 不加印字免费 / 加印字 `+$20.00`

## 右屏裁切

右栏大约只能放下完整 UI 的左 3/4。正确结果：

- 左列预设图完整
- 右列预设图只露出一部分
- `产品定制` 完整
- `预设列表` 右侧被切，成品上大约只看到 `预设`

错误结果：两个 tab 都完整挤在窄栏里，或者右列图和左列一样宽。

## 取材

Shopify 店：

```text
https://<shop>/collections.json
https://<shop>/collections/<handle>/products.json?limit=50
https://<shop>/products/<handle>.json
```

先看商品 JSON 里的 `title`、`variants.price`、`options`、`images[].src`，再下载图片并打开确认画面。不要只凭文件名选图。

预设列表选图：花束、数字、造型、布置要能一眼分开。不要 8 张都是同一束气球换背景。

## 导出

在 Git Bash 中：

```bash
"/c/Program Files/Google/Chrome/Application/chrome.exe" --headless=new --disable-gpu --hide-scrollbars --disk-cache-dir="C:/Users/lance/AppData/Local/Temp/chrome-poster-shop" --window-size=1080,1920 --virtual-time-budget=6000 --screenshot="C:/Users/lance/Documents/projects/xituan_module/xituan_agent/html/promo/export/<shop-slug>.png" "file:///C:/Users/lance/Documents/projects/xituan_module/xituan_agent/html/promo/<shop-slug>/poster.html?v=1"
```

导出后确认 PNG 宽高是 1080×1920，再打开图检查裁切、页脚和购物车按钮。

工作成品默认写到 `xituan_agent/html/promo/export/<shop-slug>.png`。skill 目录里的 `examples/happyballoons.png` 是已验收样张，换店时不要覆盖它，除非用户要求更新样张。
