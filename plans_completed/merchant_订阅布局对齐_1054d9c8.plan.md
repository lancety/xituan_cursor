---
name: Merchant 订阅布局对齐
overview: 【completed 2026-12-08】把 merchant app 订阅页按 CMS 的区块顺序和宽屏断点重排，并补上当前订阅操作与 AI 用量。Android 按表价加购；iOS 走消耗型 IAP。
todos:
  - id: api
    content: merchant subscription cancel APIs + AI credit API client; sync paymentMethod type in merchant codebase checkout
    status: completed
  - id: current-panel
    content: Current subscription panel + timeline + usage grid (768 breakpoint) wired to existing actions
    status: completed
  - id: ai-panel
    content: AI lists; Android prepaid-style native pay at list AUD; iOS consumable IAP at base×1.15 snapped to Apple tier
    status: completed
  - id: screen
    content: Reorder SubscriptionPlansScreen leading to match CMS, keep plan table last
    status: completed
isProject: false
---

# Merchant 订阅管理对齐 CMS

## 现状

CMS [`SubscriptionPlanComparison.tsx`](xituan_cms/src/components/subscription/SubscriptionPlanComparison.tsx) 顺序是：当前订阅面板（含管理按钮、预付/换套餐时间线）→ 内嵌用量 → AI 用量 → 套餐对比表。

Merchant [`SubscriptionPlansScreen.tsx`](xituan_app_merchant/src/screens/SubscriptionPlansScreen.tsx) 只有简化当前状态、纵向用量条、套餐表。没有管理按钮，也没有 AI 块。API 已有 billing portal / resume，缺 CMS 的 `POST /cancel`、`/cancel-pending-plan-change`、`/cancel-deferred-recurring-intent`。

AI 接口已在 [`cms-ai.routes.ts`](xituan_backend/src/domains/ai/routes/cms-ai.routes.ts)（`/api/admin/ai/credits/*`），merchant 可沿用现有 admin JSON 客户端。Merchant 的 codebase 副本里 `iAiCreditPaymentHistoryItem` 还没有 `paymentMethod`，实装时以 backend/CMS 已改的类型为准，同步到 merchant 的 `xituan_codebase` 工作副本。

## 页面结构

[`SubscriptionPlansScreen`](xituan_app_merchant/src/screens/SubscriptionPlansScreen.tsx) 的 `leading` 改为与 CMS 同序：

1. 当前订阅卡：套餐名、账期/状态、周期结束取消提示、管理说明。有 `actions` 时出按钮：账单门户、绑定/恢复月订、取消月订或取消已预约月订、撤销待生效换套餐。Apple/Google 渠道只显示商店管理说明，不露出这些网页侧按钮（与 CMS `storeHint` 一致）。
2. 预付→月订时间线、待生效换套餐：窄屏上下排，宽屏左右排（对齐 CMS `subscription-status-switch-flow` 在 `max-width: 767px` 变纵向）。
3. 用量：产品 / 成员 / 存储。宽度 ≥768 三列，否则一列（对齐 `.subscription-status-usage-grid`）。
4. AI 用量卡：含额度进度、加购剩余/即将到期、三个列表（近期调用、加购使用中、充值历史）。Token 用 k/m/b、最多 3 位小数；时间去年；表宽 `min(列宽×2, 100%)`，超出横向滚动。支付方式按 `paymentMethod`：`STRIPE_CARD` / `OMIPAY_WECHAT` / `OMIPAY_ALIPAY`。
5. 现有套餐对比表保持在最后，购买渠道逻辑不动（iOS IAP / Android 钱包）。

## 加购入口

- **收费与到账分开。** 三档加购数量始终是 20 / 50 / 100，入账也是这三档，不把实付金额写进额度。
  - CMS、商家端 Android：按表价收 A$20 / A$50 / A$100。
  - iOS：只走消耗型 IAP。商店实付是基数 ×1.15 后的 Apple 价位：A$23.00 / A$57.90 / A$115.99（100×1.15=115.00，Connect 没有这一档，下一档是 115.99）。App 读 StoreKit，不写死标价。本地 `snapUpToAppleAudTier` 把整数美元都算进价位，和 Connect 不一致，以 Connect / StoreKit 为准。

Connect 已建三个消耗型草稿（喜团运营 / 6820316006，基准国澳大利亚，全部国家或地区，简体中文展示名已填）。状态都是 Prepare for Submission，未提交审核（还没有审核截图，当前 4.3.2 包里也没有购买入口）：

- `au.com.xituan.merchant.ai.credit.20` — AI Credit 20 — Apple ID 6844560079 — 商店实付 A$23.00
- `au.com.xituan.merchant.ai.credit.50` — AI Credit 50 — Apple ID 6844560693 — 商店实付 A$57.90
- `au.com.xituan.merchant.ai.credit.100` — AI Credit 100 — Apple ID 6844561648 — 商店实付 A$115.99

提交审核的版本必须包含这三个 product id 的购买流程，并在该版本上提交这三个消耗型商品；只在 Connect 建商品、旧包里没有对应购买，审核和商店都不会卖。

- **Android：支付选项与会员预充值同一套**（[`MerchantBulkPrepaidCheckoutModal`](xituan_app_merchant/src/components/subscription/MerchantBulkPrepaidCheckoutModal.tsx)）：卡；设备支持时的 Apple Pay / Google Pay；微信；支付宝。先选金额，再选方式，再拉起对应原生支付。Android 仍按表内澳币原价（20/50/100），不加 15%。
  - 卡：现有 Stripe PaymentIntent + [`merchant-stripe-subscription-pay.util.ts`](xituan_app_merchant/src/utils/merchant-stripe-subscription-pay.util.ts) 的 PaymentSheet。
  - 微信 / 支付宝：checkout 增加 `client: merchant_app`（与预付 `bulk-purchase` 相同）。backend 在该标记下走 `makeAppOrder`，返回 `omipayOrderString`。微信平台码 `WECHATPAY`（要 `WECHAT_MERCHANT_APP_ID`），支付宝平台码 `ALIPAYONLINE`（不是网页二维码的 `ALIPAY`）。App 用现有 [`merchant-omipay-pay.util.ts`](xituan_app_merchant/src/utils/merchant-omipay-pay.util.ts) 拉起钱包。
- CMS / Android 落库 `payment_method` = `STRIPE_CARD` / `OMIPAY_WECHAT` / `OMIPAY_ALIPAY`。OmiPay 的 `ALIPAYONLINE` 只出现在下单参数里。iOS 入账用新值 `APPLE_IAP`（订单枚举里没有商店内购）。Apple 退款 / 撤销通知按订阅同一路径处理：扣回该笔加购尚未使用的数量。
- CMS 不传 `merchant_app`，继续二维码。同一 `notifyUrl`；[`subscription-omipay-webhook.controller.ts`](xituan_backend/src/domains/subscription/controllers/subscription-omipay-webhook.controller.ts) 已按 AI 订单号 `completeIfPaid`，APP 单与二维码单共用。付完后 App 再轮询 `GET /credits/payments/:id`。

### 对外文案

充 20 只表示加购了 20，不是「20 澳元等值的某家大模型」。扣 token、按模型单价折算都留在账内，界面和商店文案都不写这层换算。

- 档位和余额只用数字 20 / 50 / 100，称「AI 用量加购」。不要写「A$20 额度」「值多少模型」「可买多少 token」。
- 用户看到的付款金额是这次实际要付的钱（Android 表价 20/50/100；iOS 用 StoreKit 标价）。商品名里不再放 A$，避免和实付价、模型价值缠在一起。
- Connect 展示名改为「AI用量加购 20 / 50 / 100」。描述改为「喜团商家端 AI 用量加购。」删掉现在的「AI用量 A$20」和「对应 A$20 额度。」（草稿里还是旧文案，提交审核前要改掉。）
- 商家端用量卡按这个说法写，不要照抄 CMS 现有的 `A${remaining} / A${total}`、`A${amount}`。CMS 那几条同时改成同一口径，避免网页仍把余额说成澳元模型额度。

## 主要改动文件

- iOS：消耗型商品目录（三个 product id）+ 校验接口发额度（对照现有 `verify-apple-iap`）。`payment_method` 约束要能记下这笔 IAP。
- [`ai-credit-checkout.service.ts`](xituan_backend/src/domains/ai/services/ai-credit-checkout.service.ts) 与 checkout 类型：`merchant_app` 时 MakeAPPOrder，响应增加 `omipayOrderString`。
- [`merchant-subscription.api.ts`](xituan_app_merchant/src/api/merchant-subscription.api.ts)：补三个 cancel 接口。
- 新建 `merchant-ai-credit.api.ts` 与 `MerchantAiCreditPanel`、`MerchantSubscriptionCurrentPanel`。
- [`zh_cn.json`](xituan_app_merchant/src/i18n/messages/zh_cn.json) / [`zh_tw.json`](xituan_app_merchant/src/i18n/messages/zh_tw.json) / [`en.json`](xituan_app_merchant/src/i18n/messages/en.json)：补当前面板与 AI 文案。加购只写数量，不写「A$ 额度 / 模型等值」。CMS `messages` 里 `aiCreditTopupMeta`、`aiCreditPackAmount` 等同类句子一并改掉。
- 断点用 `useWindowDimensions`，阈值 768，颜色走现有 `useAppTheme`。
