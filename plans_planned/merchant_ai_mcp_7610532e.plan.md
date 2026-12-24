---
name: Merchant AI MCP
overview: 【planned】CMS 只读助手已落地。商家 App 先发打字、按住说话、手动流式，不听唤醒词。之后再加：打开流式后才听唤醒词，方便开流式后不拿手机用纯语音对话。商户启用语言与套餐语言上限不在本计划实施。
todos:
  - id: codebase-contract
    content: xituan_codebase：助手 chat/tool envelope、navigation、epAiUseCase 新用例类型
    status: completed
  - id: tool-registry
    content: backend：只读工具已接上，含活动名、当前活动订单筛选、口语日期发货单/结算单。工具不接受模型自编的 id
    status: completed
  - id: assistant-agent-api
    content: backend：chat 已接上。助手模型按所选模型卡货币和该卡高峰窗口扣同一份额度；转写按美元/分钟，0 不扣，不加量比例。
    status: completed
  - id: mcp-manifest
    content: 清单与聊天共用注册表。MCP 传输已接上 POST /api/mcp 和 OAuth。GET/POST /assistant/tools 仍是 CMS 登录下的同形 HTTP
    status: completed
  - id: cms-assistant-ui
    content: CMS 文字助手、按住说话、浏览器唤醒和切段流式已接上。仍等你在 CMS 上确认
    status: pending
  - id: merchant-app-ui-nav
    content: 商家 App 已有文字助手、结果卡和前往，订阅页已有用量和加购
    status: completed
  - id: voice-stt
    content: 先发商家 App：打字、按住说话、手动流式。本版不听唤醒词
    status: pending
  - id: stream-gated-wake
    content: 之后才做：打开流式后才听唤醒词；空闲退回只听唤醒词；关掉流式后彻底静默。方便开流式后不拿手机用纯语音对话
    status: pending
  - id: entity-link
    content: backend：商品和活动名闭集打分。叫法存在 merchant.product_name_aliases，按 merchant_id HASH 50 分区。认可后才写入
    status: completed
  - id: research-doc
    content: 已写 docs/merchant-voice-entity-resolution-research.md；定稿后可链到 devGuide
    status: completed
  - id: devguide
    content: 已写 devGuide/ai/merchant-assistant-read-tools.md，并更新 README 索引
    status: completed
isProject: false
---

# 只读 AI 助手：先做 CMS 网页，再做商家 App

关联 planned 项：商户启用语言与套餐语言上限，见 [merchant_enabled_languages_7c3e91a2.plan.md](./merchant_enabled_languages_7c3e91a2.plan.md)。本计划实施时只消费当时已启用、且已有对应语言产品名的数据；不实现语言选择、套餐上限、24 小时切换限制或翻译审核流。

## 实现反馈（2026-12-16）

下面几条按已经落地的 CMS 助手改口。和后文冲突时，以更晚的「实现反馈」为准。

- 当前打开的对象只在用户说出「这个」「本」加对象、「该页」加对象时才限定。没有这类指代时，不按当前页收窄。这是给解析模型的理解规则，不在服务端用中英文关键字做前门。
- 「有产品的分类」是分类列表，不是当前产品缺了某个属性。列表请求不说「该对象上没有这个属性」。`ask` 只用于成分、描述这类写在对象上的资料。
- 多对象列表走 `query_records`。对象包括产品、产品分类、活动、新闻、发货单、结算单，可按允许的字段筛选和排序。「最近编辑的产品」是产品按更新时间降序。分类可筛「有产品」，卡片带产品数。
- 一次列出至少 20 条。聊天卡片末尾有「加载更多」，用同一份查询取下一页，不再调模型。名称分不清时仍最多 3 条，没有加载更多。
- 没有内容的话题不写成「新聊天」。顶栏不显示「助手」。空话题的选择框占位是「AI助理新对话」。新聊天按钮前有加号。右侧「说明」最多两个字，和主菜单「使用说明 / AI助理」打开同一页。
- 使用说明截图用亮色，宽不超过 500px，长按内容。说明页只写 S3 相对路径 `user_guide/<菜单>/image/<内容>_<6位数字>.png`。本地目录 `xituan_agent/user_guide/` 不进 git。AI 助理两张已在 dev：`user_guide/ai_assistant/image/assistant_panel_184726.png`、`user_guide/ai_assistant/image/category_cards_593014.png`。生产要等明确部署，再从 dev 复制。
- 模型没有会话记忆。历史保留当时的回复文字，即使那一轮有卡片。轮次上限见 2026-12-17。

## 实现反馈（2026-12-17）

- CMS 聊天在 `Accept: text/event-stream` 时先推卡片，再推一句回复。商家 App 仍读整段 JSON。一次最多收下 40 轮；最近 6 轮保持结构化，用来认「第二个」；更早的收成不超过 2000 字的笔记，不能拿来点卡片。
- MCP 传输已接上。`POST /api/mcp` 做 `initialize`、`tools/list`、`tools/call`、`ping`。发现文档在 `/.well-known/oauth-protected-resource` 和 `/.well-known/oauth-authorization-server`。授权把浏览器转到 CMS `/oauth/mcp`，已登录用户确认后换令牌。访问令牌 1 小时，刷新令牌 14 天，都用现有 `JWT_SECRET` 签名，受众是 MCP 自己的地址，范围 `assistant_read`。CMS 登录令牌不能调用。没有第二把钥匙，也没有新表。授权码 60 秒内可重复使用，刷新旧令牌不会作废。对外结果带 `display` 和 `data`，不带 `navigation`。语音、唤醒、聊天和叫法写入不在这个面。没有用官方 SDK。
- 订单分零售 `REGULAR`、预定活动 `PREORDER`、团购活动 `OFFER`。没说种类、也没点明某一个活动时，先问要查哪一种，不用当前打开的页面。说了种类但没点名活动，数这一种的全部。点了活动名、卡片或「这个」，只数那一个活动。用户用任何语言表示三种都要时，由解析模型设 `allKinds`，三种各数一张，服务端不匹配词表。没点明状态时，统计排除已删除、已取消、已过期，已送达计入。卡片写明排除了什么。

## 实现反馈（2026-12-21）

下面按当前决定改口。和后文冲突时，以本节为准。

- 商家 App 先发不带唤醒词。输入是打字、按住说话、手动流式。打开流式后持续听并转写；约 12 秒无交互关掉流式并停麦。
- 之后再加流式会话里的唤醒：只有打开流式后才听唤醒词。长时间无交互退回只听唤醒词，流式保持开着，界面写明在等唤醒词。关掉流式后唤醒词也不听，麦克风完全关掉。目的是商户打开流式后可以不拿手机，用纯语音继续问助理。
- CMS 仍可在打开助理后听唤醒词，和 App 先发版分开。

## 实现反馈（2026-12-20）

下面按当前代码改口。和后文冲突时，以本节为准。

- CMS 实时唤醒用浏览器 `SpeechRecognition` / `webkitSpeechRecognition`。Chrome 默认把麦克风音频送到 Google 在线识别。本机只做拼音匹配，同音字可以命中。没有唤醒前 1 到 2 秒音频缓存。命中后打开助手，唤醒词后面的文字直接当这一句。界面文案仍写「本地听唤醒词」，和实现不一致。
- CMS「流式」在本机按静音切段，整段 `POST /assistant/transcribe`。界面不显示未定稿半句。后端对这段 PCM 走 AWS Transcribe streaming。
- SharedWorker 记下各页是否开过助手、焦点和可见，用来选举唤醒页；对外广播流式开关、麦克风占用和唤醒页。没有先放再拿的回执，也不保存读出、当前页或话题。话题按商户和用户存在本机 IndexedDB，换页仍是同一套话题，不按页面拆开。
- 助手模型按 Platform 所选档位或直选模型卡计费，货币跟该卡，高峰窗口也跟该卡。人民币直接扣，澳币和美元先按汇率换成人民币额度。转写在 Platform 按美元/分钟填写，先换成澳币，再按澳币兑人民币扣额度。0 单价不扣。浏览器唤醒识别不走本项目转写，不扣 ASR。
- Chat 响应是 `sessionId`、`replyText`、`toolResults`、`navigations`、`aliasPending`、`recordList`，没有 `messages[]`。有 `ask` 时，命中后仍会再写一句资料回答。
- 商家 App 已有文字助手：内存会话、整段 JSON、结果卡和前往。入口是右上角浮动按钮。宽度 ≥ 768 用右侧 400px 列，更窄用底部弹页。请求带当前页、上一轮商品和结果 id，不带历史。没有语音、唤醒、加载更多。字段名只翻译了一部分，枚举值仍显示原始字符串。订阅页已有用量和加购；近期调用仍只显示 token。
- 名称打分在查询时用 `pinyin-pro` 现场转拼音，没有预计算拼音表。闭集匹配会剥一层中文口头语。流式关闭指令在 CMS 前端用固定句子判断。
- 客户只查本店 `user_client_merchants`。可以按昵称列出客户，或读一位客户最近一张订单上的收货人、收货电话、收货地址。不读账户登录手机，不读账户邮箱，不查 `/api/admin/users`。客户姓名不代替订单种类。微信商户端客户列表仍会返回账户手机；助理不走那条。

## 目标与边界

**第一期（本方案）**
- 宿主：[`xituan_cms`](xituan_cms) 已登录的 MainLayout。网页允许麦克风后，可以按住发语音、在页面打开时实时听个人唤醒词，或开启流式交流
- 能力：**只读查询 + 结构化回答 + 跳转现有 CMS 页**；不做文案/翻译等生成类能力
- 商家 App 使用同一套后端和工具，排在 CMS 可用之后
- 实体范围：商品、活动（团购/预定）、活动订单（含过滤列表）、活动内某商品件数、发货单、结算单（数量/是否已付款/是否已发邮件等确认信息）
- **账本暂不进第一期**（App 侧仍为 Placeholder，无现成读封装）

**非目标（后续）**
- 顾客 App / 微信小程序助手
- AI 平台聊天 UI（只保证后端工具契约可挂 MCP）
- 写操作（改库存、发邮件、改状态等）
- 商户选择启用语言、套餐多语言数量上限、切换启用语言时的批量翻译与人工确认。这些单独规划，不在本计划实施。关联计划：[merchant_enabled_languages_7c3e91a2.plan.md](./merchant_enabled_languages_7c3e91a2.plan.md)；台账：`xituan_agent/devGuide/planned-work/entries/2026-12-merchant-enabled-languages.md`

**关于「不用 AI 生成」**：第一期仍会用 LLM 做**意图理解与 tool 选择**（agent loop）；业务事实一律来自工具读接口，模型不编造数量/状态。

**语言（强制按商户偏好，非写死中文）：**
- 以当前端的界面语言为准，对齐现有 [`epSupportedLanguages`](xituan_backend/submodules/xituan_codebase/utils/multilingual.type.ts)：`en` / `zh_cn` / `zh_tw`。CMS 用 CMS 当前语言，经请求头 `Accept-Language` 传给后端。商家 App 以后用 `appI18nUtil.getLocale()`
- 偏好英文：用户说英文 → ASR 按英文偏置 → agent 用英文理解与回复 → 热词取产品名 **en** 原值
- 偏好中文（简/繁）：界面仍可以是 `zh_cn` 或 `zh_tw`，热词都用产品名 **zh_cn** 原值。不按 `zh_tw` 另建一份
- **ASR、LLM、热词、entity link 展示名、replyText 全部跟同一 `locale`**；禁止中文专用一条链路、英文再换供应商
- ASR **必须选单一多语平台**（一次覆盖上述偏好语言；后续若 `epSupportedLanguages` 扩展，仍优先同一平台加 `language_hints`，避免按语言换栈）

## 总体架构

```mermaid
flowchart LR
  subgraph cms [CmsWeb]
    Voice[Mic_wake_or_press_or_stream]
    UI[AssistantPanel]
    Nav[OpenCmsPage]
  end
  subgraph backend [Backend]
    ChatAPI["POST /api/admin/ai/assistant/chat"]
    Agent[AiAssistantAgent]
    Registry[ToolRegistry_MCP_schemas]
    Handlers[ReadToolHandlers]
    Domain[ExistingDomainAPIs]
  end
  subgraph later [Later]
    App[MerchantApp]
    MCP[MCP_HTTP_or_SSE]
  end
  Voice --> UI --> ChatAPI --> Agent
  Agent --> Registry
  Registry --> Handlers --> Domain
  Agent -->|structured_result_plus_nav| UI --> Nav
  App --> ChatAPI
  MCP --> Registry
```

核心原则：**工具定义与执行只有一份**（schema + handler）。CMS 与日后的商家 App 都走同一 HTTP agent。日后 AI 平台走 MCP transport，挂同一 `ToolRegistry`。CMS 和 App 各自把 `navigation` 对到自己的页面；AI 平台忽略 navigation，只渲染 `display` / `data`。

## 后端设计

### 1. 新模块：助手 Agent（扩展现有 `domains/ai`，不拆平行岛）

在 [`xituan_backend/src/domains/ai/`](xituan_backend/src/domains/ai/) 增加：

| 组件 | 职责 |
|------|------|
| `tool-registry` | 工具名、JSON Schema、`readOnly`、handler |
| `ai-assistant.service` | 一次理解调用（意图、指称、派生叫法、工具参数）；可并行的只读工具同时执行；结果卡由工具数据组装。依赖上一步结果的工具才再进入下一轮 |
| `tools/read-*.tool.ts` | 只读 handler，进程内调现有 domain service / 已有 panel 逻辑 |
| `routes/cms-ai-assistant.routes.ts` | 商户鉴权链：与现有 CMS AI 一致（`authenticate` → requestContext → merchantRequired → requireMerchantAccess） |

挂载建议：`/api/admin/ai/assistant/*`（与现有 `/api/admin/ai/use-cases` 并列）。

扩展 [`deepseek-chat.client.ts`](xituan_backend/src/domains/ai/infrastructure/deepseek-chat.client.ts)：支持 `tools` / `tool_calls` 多轮；保留现有 `completeJson` 用例路径不动。

计费：复用 `AiCreditService.assertCanCall`，助手模型走 `recordAssistantModelUsage`，转写走 `recordAssistantTranscribeUsage`，用例为 `MERCHANT_ASSISTANT_READ`。模型 token 与送到 AWS Transcribe 的音频秒数，都折进商户现有的同一份 AI 用量里扣，历史仍写 `merchant.ai_usage_entries`。一次说话若同时用了识别和模型，两笔都扣。浏览器唤醒识别、名称匹配、词表更新不扣。识别或模型在供应商返回用量前失败的，不编造扣费。不另开一套余额。

用量历史在 `merchant.ai_usage_entries` 有可空整数 `billed_audio_seconds`。转写一行写实际计费秒数，token 列为 0。模型一行写 token，秒数为空。同一句若又识别又调用模型，两行都用用例 `MERCHANT_ASSISTANT_READ`。CMS 近期调用有用途列，区分翻译、账本、助手模型和转写。不足 60 秒显示秒，满 60 秒再显示成分加秒。转写行的 token 列空着，改显示计费时长。商家 App 近期调用仍只显示时间、来源和 token。

单价放在 Platform 设置里已有的「商户 AI」签。模型卡可按人民币、澳币或美元填 / 100 万 token，高峰窗口跟该卡。助手跟某一档，或直选一张已配置模型。转写单独填整段、流式两个美元 / 分钟，不套高峰窗口。扣费时用当时汇率折成人民币用量单位，不加量比例。未保存或单价为 0 时，这一项不扣。

### 2. 第一期工具清单（MCP tool 名即契约）

工具返回统一 envelope：

```ts
{
  ok: boolean;
  data: unknown;           // 给模型与 AI 平台的事实
  display: { title: string; summary: string; fields?: Record<string, string|number|boolean> };
  navigation?: {           // 仅 App 有意义；MCP/平台可忽略
    screen: string;        // 与 merchant-navigation.type.ts 对齐
    params: Record<string, unknown>;
    tabHint?: string;
  };
}
```

| Tool | 数据来源（复用） | App `navigation` |
|------|------------------|------------------|
| `search_products` / `get_product` | panel `GET /products`、admin `GET /products/:id` | `ProductEdit` `{ productId }` |
| `search_activities` / `get_activity` | panel `GET /activities/:mode/:id`、offers/preorders | `ActivityDetail` `{ mode, id }` |
| `list_orders` | panel `GET /activity-orders`（mode / modeInstanceId / modeProductId / statuses / paymentStatuses…） | `OrdersList` 同参 |
| `get_order` | panel `GET /orders/:orderId` | `OrderDetail` |
| `get_activity_product_qty` | dashboard `productStats` 或 `activity-orders`+`modeProductId` 聚合；优先补 panel 对已有 `status-stats` 的封装若更准 | `OrdersList` 带 `modeProductId` 或 `ActivityDetail` |
| `get_partner_invoice` | admin partner-invoices by id；详情含数量、`isEmailSent` 等 | `PartnerDocument` `{ kind:'invoice', id }` |
| `get_partner_summary` | partner-invoice-summaries by id；暴露 `isPaid` / `isEmailSent` / 行数量等 | `PartnerDocument` `{ kind:'summary', id }` |
| `link_partner_document` | 按口语日期定位发货单/结算单，不靠单号或标题。解析「几号到几号」「这周几」「上周几的活动」为商家时区下的日期或区间，再匹配结算单 `startDate`/`endDate`、发货单 `issueDate`，或该日对应活动所覆盖的单据。多张命中时用伙伴名或一句确认收窄 | 唯一命中时导航到对应 `PartnerDocument` |
| `link_product` / `link_activity` | **闭集实体解析**：ASR/口述 mention → 本店 catalog `id`（见 2.1） | 高置信时可带导航 |
| 日期口语 | 「3号到9号」「这周三」「上周三的活动」按商家时区换成日期/区间；周起始按商家所在地习惯，默认周一 | 供 `link_partner_document` 使用 |
| `search_*` / `get_*` | **只接受 id**（或已 link 成功的正式名）；禁止把 ASR 原文当主键 | 命中后导航 |

Handler **禁止**写库；鉴权与现有 admin/panel 同一 merchant 上下文。不经「裸 HTTP 回环自己」；优先注入现有 service，避免丢 `AsyncLocalStorage` 上下文。

第一期不用 PostgREST。单条和名称匹配仍走上面这些固定只读工具。列出一类对象走 `query_records`，见「实现反馈」。

**业务错误：** 助手接口只抛 `BusinessError`，响应用 `toApiResponse()`，不带中文句子。一次查询是单个业务对象，用形状 A。某一工具要校验多行时才用形状 B 的 `lineErrors`，面板按行提示，不改成只弹一个总码。

客户端不新写一套文案表。CMS 用现有 `cmsBusinessErrorMessageUtil.fromCaught`，键是 `errors.business.{CODE}`（已有 `AI_CREDIT_EXHAUSTED`、`AI_NOT_CONFIGURED`、`AI_PROVIDER_UNAVAILABLE`、`AI_INVALID_RESPONSE`）。商家 App 用现有 `businessErrorMessageUtil.fromCaught`，键是 `businessError.{CODE}.short`。`AI_CREDIT_EXHAUSTED`、`AI_NOT_CONFIGURED`、`AI_PROVIDER_UNAVAILABLE`、`AI_INVALID_RESPONSE` 已写入语言包。没有对应文案时用助手自己的一句通用失败，不显示 `Error.message` 或后端原文。

面板里这是一条状态或提示，不做成查询成功的结果卡，也不让模型把错误编成事实。用量用尽时停在这句，并沿用现有文案里的加量说明。

### 2.1 音近字不同：业界可靠做法 = 热词 + 闭集实体解析（L1+L2）

调研全文：[xituan_agent/docs/merchant-voice-entity-resolution-research.md](xituan_agent/docs/merchant-voice-entity-resolution-research.md)

**业界共识（Alexa / 天猫精灵 / 阿里 ASR 工程）：**

- 只靠热词 **不够**；只靠开放拼音模糊 **又吵又不准**。
- 可靠系统都是：`ASR（带词表偏置）→ Entity Resolution（mention → catalog id）`；天猫精灵进一步把抽取做成 **内容库闭集匹配**（选择题，Trie 约束输出必须是库内名）。
- Alexa：规范名+同义词 + 神经/音素 embedding 近邻；并用 ASR N-best。音素 embedding 相对纯词面搜索可大幅降错。
- 2025：词表很大时先 **热词预检索 top-N** 再偏置 ASR（BR-ASR / H-PRM），禁止一次塞全库。

**喜团优势：** 单店商品是小闭集，不必自研 Amazon 全网级模型，但 **架构必须同构 L1+L2**。

```mermaid
flowchart TD
  Mic[App_record]
  Vocab[scoped_hotword_list]
  Asr[AwsTranscribe_Sydney_with_vocab]
  Link[ClosedSet_EntityLink]
  Id[productId]
  Confirm[one_line_confirm_if_close_scores]
  Tools[get_product_by_id]
  Mic --> Asr
  Vocab --> Asr
  Asr --> Link
  Link -->|clear_winner| Id --> Tools
  Link -->|close_scores| Confirm --> Id
```

**L1 — ASR 热词（必要）：**

对象类型要等 transcript 之后才判断（商品 / 活动 / 订单 / 发货单 / 结算单）。L1 热词不能先分类再取词，而是按会话上下文预装可能被说到的正式名。

1. 页顶偏好经 `Accept-Language` 传入，只能是商铺已支持的 `zh_cn`、`zh_tw` 或 `en`。它只决定当次挂哪一份已有词表：`zh-` 挂 `zh`，`en-` 挂 `en`。不按 `zh_cn`、`zh_tw`、`en` 各建一张，也不因页顶切换建表或删表
2. 商铺支持语言用细化的 `zh_cn`、`zh_tw`、`en`。建词表时合并成两份：`zh` 和 `en`。`zh` 的词条用产品 `zh_cn` 原值，服务全部 `zh-` 变种；`en` 的词条用产品 `en` 原值，服务全部 `en-` 变种。不取 `zh_tw` 字段，也不按它再复制一份名称。对应字段为空的产品不写入
3. ASR 挂该商户对应的那一份（已上架、且上一条字段已写入）。有词表且状态是 READY 才挂；没有或尚未 READY 就普通转写。不为每次说话重建。当前打开活动或产品时，仍用商户这份，不因为页面开着就缩小
4. 因为 AWS 要求词表语言和当次转写语言一致，`zh-` 变种统一用语言码 `zh-CN` 挂 `zh` 那张表，`en-` 变种统一用 `en-AU` 挂 `en` 那张表。词表只放产品名原词，不生成英文复数，也不把复数收成单数。用户说的数和产品名的数不一致时，转写仍按听到的数出字。L2 先把本店名称读入内存，两边都收成单数再打分，命中后按产品 id 读取，不拿单数去查库。L1 不再做一遍
5. 得到定稿文字后，对象类型和筛选交给解析模型，不扫描原话里的分类词。L2 只对模型抽出的名称字符串打分。候选名用已确认写入的语言名称，范围默认是本店已上架商品。零售、供货、分类、当前活动只有模型按「实现反馈」里的指代写进标准动作时才收窄

**第一期 ASR 默认 AWS Transcribe（悉尼 `ap-southeast-2`）**：现网后端已在该区域。每个商户两张词表，名字是 `{商户id}-zh` 和 `{商户id}-en`（dev 加 `-dev`，prod 不加）。`zh` 的内容是产品 `zh_cn`，转写语言码用 `zh-CN`，服务所有 `zh-` 变种；`en` 的内容是产品 `en`，转写语言码用 `en-AU`，服务所有 `en-` 变种。澳洲延迟最低。同一套 API 覆盖当前偏好语言，以后加语言仍用 Transcribe，不换平台。

| 平台 | 多语+热词 | 上限（公开文档） | 收费（公开标价，会变） | 澳洲延迟 |
|------|-----------|------------------|------------------------|----------|
| AWS Transcribe | 有自定义词表 | **不是**每表最多 100 个词。100 是每账号每区域默认**词表文件个数**，可申请提高。单表上限是 50 KB（可申请提高），单条 ≤ 256 字符（不可提高）。须先 `CreateVocabulary` 并等到 READY，转写时引用名称；不能像阿里即时热词那样每次请求直接塞词。词表须与转写同区域 | 按秒；词表含在标准价内。悉尼批量约 $0.006/分钟；流式公开示例约 $0.01/分钟 | 最低：悉尼后端调悉尼 Transcribe |
| 阿里云 Qwen-Audio-ASR | 有热词与 language_hints | 热词最多 2000；短音频约 ≤ 5 分钟、≤ 2 GB；热词本身免费 | 3.1 flash 按 token。北京输入 0.8 / 输出 2.7 元每百万 token；新加坡 1.094 / 3.427 | 北京跨境 RTT 常见约 150–300ms，通常小于识别本身；新加坡更近。子空间新加坡暂不支持热词 |
| DeepSeek ASR | 有转写、自动检测语言；无热词，不能做 L1 主路径 | ≤ 120 秒、≤ 8 MiB；不支持流式 | $0.116/小时（限时半价 $0.058），按秒进位 | 国内接口，有跨境延迟 |

**商户词表（产品名）：** 准确度敏感的目前只有产品。商铺支持语言是细化的 `zh_cn`、`zh_tw`、`en`。词表在建的时候合并成 `zh` 和 `en`，不跟着 CMS 页顶偏好单独建。页顶偏好只能选该商铺已经支持的细化语言，所以选中的语言一定落在某份已有词表上。增删词表只发生在商户调整商铺支持语言、从而让某一合并集合出现或消失时。商铺语言选择还没做。当前每个商户的商铺语言固定为 `zh_cn`、`zh_tw`、`en`，对应词表就是 `zh` 和 `en`。页顶偏好可以随时改，范围只限这三项。套餐上限、切换审核仍见关联计划，不在本计划实施。

- 商铺语言是 `zh_cn`、`zh_tw`、`en`。词表只有合并后的 `zh` 和 `en`。AWS 一张词表绑定创建时的语言，转写语言必须一致，所以 `zh-` 变种都转写成 `zh-CN` 并挂 `zh` 那张表，`en-` 变种都转写成 `en-AU` 并挂 `en` 那张表。不另建 `zh-TW` 词表
- 词表内容：已上架、且对应字段已写入的产品名原词。不把英文单数扩成复数，也不把复数收成单数。AWS 不会把这两种说法当成同一个 Phrase。单复数不一致由 L2 在内存里把两边都收成单数后打分，命中后按产品 id 读取，不拿单数去查库。先只保留已上架商品。单表超过 50 KB 时，从最长的名字开始丢，丢掉的名字交给 L2
- 已核对 AWS 官方字符集：`zh-cn-character-set` 不含英文字母、数字、全角字母数字、连字符、`/`、`_` 及其他间隔符号；`zh-tw-character-set` 同样不含英文字母和数字，间隔符号里只有半角 `-`。写入用 Phrase 列表，不用带 `DisplayAs` 的词表文件。含不允许字符的名称整条跳过，原名留给 L2。英文名里的空格在 Phrase 里写成连字符。不能写入的条目不得导致整表失败
- 页顶切换语言偏好不创建、不删除词表。当前商铺语言是 `zh_cn`、`zh_tw`、`en`，词表是 `zh` 和 `en`，所以这个切换总有集合可挂
- 7 天保留期属于商铺语言设定（`zh_cn`、`zh_tw`、`en`），不是页顶偏好，也不是「多久没人用语音」。商铺语言能力还没做，因此现在不按 7 天删除。以后商铺去掉 `zh_cn` 或 `zh_tw` 时，只要另一种中文还在，`zh` 词表就保留；两种中文都去掉并过了保留期，才释放 `zh`。去掉 `en` 并过了保留期，才释放 `en`
- 词表名：`{商户id}-zh`、`{商户id}-en`。dev 加后缀 `-dev`，prod 不加。demo 不建、不挂 L1，只用 L2，并提示该功能不完整、只展示基础能力。staging 不在这次范围
- 这次上线部署跑一次临时任务，为现有商户建 `zh` 和 `en`。之后只在商铺语言设定使某一合并集合出现或消失时增删。页顶切换不建不删
- 只有产品某个语言的名称变了，才更新那一份词表。`zh_cn` 名称变了更新 `zh`，`en` 名称变了更新 `en`。库存、价格、上下架和其他属性不更新。含不允许字符或放不进 50KB 的名字不写入，由 L2 兜底。超出时从最长的名字开始丢
- 重新生成期间本次转写不挂词表，交给后面的闭集匹配
- 更新期间若尚未 READY：本次转写不挂词表，不阻塞说话
- 进入活动时不为该活动重建 AWS 词表。匹配时额外带上该活动的商品 id 和名称，只在这个范围内打分。问全店时再用全店已上架商品名
- 默认每区域 100 个词表文件。按商户乘以实际保留的语言数估算，上线前在悉尼区申请提高 **Total vocabulary limit**。单表 50 KB 不够时再申请 **Custom vocabulary size limit**
- 提高配额：文档只写明可对可调整配额申请提高，较小幅度常自动通过，较大幅度交支持审核，可能批准、部分批准或拒绝。没有公开的资质门槛（例如必须付费支持计划）。Basic Support 即可提配额申请。申请提高本身不收费；自定义词表含在 Transcribe 标准按时长费用里，不另收词表费
- 同时创建/更新词表默认最多 10 个，重建要排队
- 按住说话单次最长约 60 秒
- 费用按音频时长，不按产品数或词表条数。250 个、每个不超过 30 字符的产品名，词表体积远小于 50 KB，且词表本身不另收费。按批量约 $0.006/分钟估算：每次说话约 5 秒时，约 $0.0005/次；一天 50 次约 $0.025，一天 200 次约 $0.10。流式若按约 $0.01/分钟，大约再高六成。以上不含后面的大模型调用费

**理解与匹配（一次模型调用 + 本地打分）：**

ASR 只负责把语音变成文字，并按词表提高按库内名称说出时的识别偏向。顺序颠倒、只说一部分、换一种叫法，都在后面的闭集匹配里处理。两步前后衔接，查询等这一轮文字定稿后再做。

一次模型调用同时得到：意图、去掉口头语后的最终意思（含改口后的说法）、一个或多个商品指称、是单个、多个还是一类、少量派生叫法、是否沿用上一轮商品，以及属性、位置、比较条件。互不依赖的只读工具并行执行。数量和状态用工具数据直接生成结果卡；需要补充说明时再流式生成短句。系统提示、工具定义和示例放在请求前部并保持顺序不变，以便命中 DeepSeek 上下文缓存；当前这句话、当前页面和上一轮对象放在末尾。

指代交给解析模型，不在本地用「这个」「第二个」这类词做短路。当前页只在「实现反馈」里的那几类指代时限定。名称分不清时最多 3 条候选。列出一类对象不收成单个商品，每页 20 条。

会话保存：上一轮结果列表及顺序、当前页面、当前活动。历史里保留回复文字。模型不抄写卡片 uuid。

**L2 — 闭集 Entity Link：**

候选默认是本商户已上架商品。活动、零售、供货、分类只在解析模型按「实现反馈」写进标准动作时才收窄，不按当前页或句中的分类词自动收窄。名称用当前语言已确认写入的展示名。查询时用 `pinyin-pro` 现场转拼音，不把全店商品名放进模型上下文。

中文去掉空格和标点后转成无调拼音音节。英文转成小写并按词切分。匹配按下面的顺序打分：

1. 正式名相同，直接得到该商品 id
2. 音节相同且顺序相同（同音异字），得到该商品 id
3. 音节内容和次数相同、顺序不同，得到该商品 id
4. 说出的音节都能在商品名里找到时，按覆盖程度匹配。商品名可以留有没说到的字。例如「树莓桑葚碱水」可以对应「桑葚树梅乳酪碱水」
5. 本店商品名里反复出现的音节权重低，只出现在少数商品名里的音节权重高。命中至少要覆盖说出内容里的高权重音节。只说「碱水」这类共用词时，不定成某一个商品
6. 说出的音节对不上任何候选时降分。口头语不参与匹配

叫法分两层。侧表里已经接受过的叫法，下次直接参与匹配，不再为同一叫法调用模型。侧表还没有时，第一次理解可以带回少量派生叫法，与原称呼一起打分。正式名和侧表叫法优先于当次派生。派生叫法只用于查找，不写入顾客可见的商品名。

叫法侧表放在 `merchant` 架构，按 `merchant_id` 做 HASH 50 分区。用户接受这次结果时，把当次用到的派生叫法写入侧表，关联该商品、商户和语言。接受不依赖点击。点选结果、点「前往」、说出确认或前往（如「对」「就是它」「打开」），以及下一句接着问这个商品（数量、状态、「它还有多少」），都算接受。按住说话和流式相同：用定稿后的下一句判断，不用还在变化的半句。只是没有说话、也没有点选，不算接受，不写入。用户用语音或点选改到另一个商品时，叫法记到被选中的商品上。说出「不是这个」「错了」，或关掉未确认的候选时，不写入。侧表不向顾客展示。

分数按 0 到 1。只有一个商品覆盖了说出内容里的全部高权重音节，且说出内容的覆盖不低于 0.6 时，直接用这个商品。有两个及以上商品都过了高权重覆盖时，第一名比第二名至少高出 0.2 才自动选定；差距小于 0.2 时，返回按分数排序的最多 3 个 id，用当前语言给出可点选候选。没有任何商品能覆盖高权重音节时，结果为未命中。

活动名同理 `link_activity`。下游工具只认 id。

**明确不做：** 开放全库拼音乱搜、让模型直接指定商品 id、把全店商品名放进提示词、第一期在用户可能还没说完时就开始查询、第一期自研 Speech2Slot 或音素神经网络。

**打字输入：** 同样走理解和 L2；无 ASR 则跳过 L1。

### 3. MCP 兼容层（第一期做出可挂载形状，平台 UI 后做）

- 在 codebase 或 backend 定义 **与 MCP `tools/list` + `tools/call` 同构** 的 registry 导出（name / description / inputSchema）。
- 第一期交付：
  1. HTTP agent（App 用）
  2. 一份 **MCP tool manifest**（JSON）+ 内部 `callTool(name, args, ctx)`  
  3. 可选薄封装：后续加 `@modelcontextprotocol/sdk` 的 Streamable HTTP/SSE server 时只做 transport，不重写业务
- 2026-12-17：清单与聊天共用 `callAssistantTool`。`GET/POST /assistant/tools` 仍是 CMS 登录下的普通 HTTP。标准 MCP 传输和 OAuth 已另接在 `POST /api/mcp`，细节见上面的实现反馈。外部平台的聊天界面仍不在第一期。

共享类型放 [`xituan_codebase`](xituan_backend/submodules/xituan_codebase)（如 `typing_api/ai-assistant.*`），供 App 解析 `display` / `navigation`。

### 4. Chat API 契约（App）

`POST /api/admin/ai/assistant/chat`

- Request：CMS 带 `sessionId`、`message`、当前页、当前活动、当前对象、`history`、上一轮商品和结果。商家 App 带 `sessionId`、`message`、当前页、当前活动、当前对象、上一轮商品和结果 id，不带 `history` 和 `previousResults`。locale 以 `Accept-Language` 为准（与 `merchant-ai.api.ts` 一致）
- Response：`{ sessionId, replyText, toolResults[], navigations[], aliasPending, recordList }`  
  - `replyText`：语言 = 偏好 locale；事实仍以 tool `data` 为准
  - `navigations[]`：本轮可点击跳转
- Agent system / tool 描述：按 locale 选用提示词模板（中/英/繁），**同一 agent 实现**

会话记录第一期只放在本机浏览器（IndexedDB），按商户和用户分开，不写服务器，不落 OpenIM。刷新、关掉标签页后话题还在，可以再打开继续。每次请求把本话题里的上一轮商品、结果顺序、当前页面、当前组件一并带上，服务端不靠这些记录来还原聊天。

## CMS 设计（第一期，[`xituan_cms`](xituan_cms)）

助手挂在已登录的 MainLayout 上，不放到 PartnerFacingLayout。允许麦克风之后，用户留在当前 CMS 页也能用语音。现在每个页面各自包一层 MainLayout，换页会拆掉这一层。听唤醒的麦克风要挂在换页时不会拆掉的外层框上，否则从商品页走到订单页时麦克风会断。

**麦克风允许之后的三种用法**

- **按住发语音：** 按下开始录，松开后去掉首尾静音，整段送到转写，定稿文字再进入查询。单次最长约 60 秒
- **实时听唤醒：** 只在已经打开过助手的标签页里听。焦点页开过助手时由这一页听；焦点页没开过助手时不听。都没有焦点时，最近一次开过助手且仍可见的那一页听。该页关掉后，交给下一个仍开过助手的页。没打开过助手的页不听，也不会因为页面够宽就自动打开助手。识别走浏览器 `SpeechRecognition`，Chrome 会把音频送到在线服务。本机用确认后的说法做拼音匹配。命中后在这一页打开助手，并带上接着说的文字。没有唤醒前音频缓存。
- **流式交流：** 开关是浏览器里的一个全局状态，不绑死在打开它的那一页。同一时刻只有一条流。麦克风跟着当前焦点页走，这句话写进当前话题。话题按商户和用户存在本机，不按页面拆开。本机按静音切段后整段转写，定稿后再查询。界面不显示未定稿半句。说出关闭指令或关掉开关则结束流式。回复先出结果卡和文字。读出开关开着时，再用本机语音把这句回复读出来

唤醒词仍按用户账户保存，CMS 和以后的商家 App 用同一条最新设定。未设定时，实时唤醒不启用，按住发语音和打字仍可用。网页没有系统级唤起，不能在浏览器外面把 CMS 叫起来。

**入口按钮**

桌面和移动都放在顶栏右侧，和语言、主题同一排。再点一次收起助手。左侧主菜单保持不动，用来换页面。任何宽度下助手都不自动打开，宽屏只是打开之后用固定列，不是一进页面就出现。

**打开后**

- 内容列最大 1660px，外框平时最大 1900px（240 菜单 + 1660 内容）。主菜单在视口 ≥ 1280px 时显示，这时内容列是 1040px（240 + 1040）。≤ 1279px 菜单收起。
- 桌面视口 ≥ 1680px（240 + 1040 + 400）且助手打开：插入固定 400px 助手列，内容列保持至少 1040px，和菜单刚出现时一样宽。视口再加宽，内容列跟着变宽，直到 1660px（视口 2300px：240 + 1660 + 400）。助手打开时外框上限从 1900px 放到 2300px，否则 1900px 会把内容列卡在 1260px。助手在内容列右侧，不盖住页面。点「前往」在中间页面打开。
- 视口 768px 到 1679px：用现有 [`CmsSlidePanel`](xituan_cms/src/components/layout/CmsSlidePanel.tsx) 右弹页，宽 400px，不加遮罩。768px 到 1279px 主菜单已收起，同样用右弹页，不用底部弹层。左边菜单或顶栏菜单可以点着换页。关掉后内容重新露出。助手挂在外层框上，换 CMS 页面时这段聊天还在。主菜单列不改成助手。
- 移动（< 768px）：从底部升起的面板，停在顶栏下面，顶栏仍可点。收起后面板关掉，人还在当前页，可以去点菜单换页。右上角再打开，还是刚才那一段聊天。输入条贴在键盘上方。
- 助手在自己的层里，不去替用户改页面里的控件。点气泡「前往」时：宽屏固定列和右侧弹页都不关闭，中间换成对应内容。下弹页收起当前这一层，助手并不因此关掉。收起期间流式可以继续，新的回复照常记进这段聊天；再次打开时，隐藏期间产生的文字也在。已经开着编辑页时再打开或唤醒助手，说「这个」指这条编辑中的对象。
- 话题存在本机。没有内容的话题不保存。有内容的话题可以改回去继续。唤醒词在助手面板里录。录完给出文字，用户可改错字。保存确认后的说法、这段录音和更新时间。识别走浏览器在线服务，本机用确认后的说法做拼音匹配，不把原始录音当作唯一声学模板。未设定时实时唤醒不启用。界面仍写「本地听唤醒词」。
- 换页或换组件后，「这个」「它」改指新组件。窗口拉过 1680px、768px 时面板只换外壳。按住说话用按钮，不占用会打进表单的全局按键。

**多个标签页和流式跟着谁**

麦克风同一时刻只有一处。流式开着时，其他页不能再占用麦克风。某一页只打开助手、不开语音时，不另开一条流；同一话题的气泡可以在打开它的页里看见，这一页在流式没被别处占用时仍可以按住发语音。读出也只在当前焦点页播放，避免两个标签页一起出声。录音打开回声消除，读出来的声音不当作用户的下一句。

浏览器没有能跨标签页拿麦克风的全局服务。Service Worker 接触不到麦克风。各页连到同一个 SharedWorker。Worker 记下各页是否开过助手、是否焦点、是否可见，用来选举唤醒页；对外广播流式开关、麦克风占用和唤醒页。Worker 不录音，也不替页面连着转写，也不保存读出、当前页或话题。不支持 SharedWorker 时不回退到 Web Locks，也不启动唤醒、流式和跨页麦克风。文字聊天仍可用。用当前界面语言提示。移动设备的提示建议改用商家 App。桌面的提示说明这个浏览器不能使用语音助手。当前 Chrome、Edge、Firefox、Safari 16 及以后（含 iOS 16）都有 SharedWorker。没有的是 Safari 15.6 及更早、旧版 Edge 18 及更早、IE，以及 2026 年 5 月以前的 Android Chrome。Worker 不能申请麦克风，也不能把这一页的点击授权带去另一页。第一次允许必须在用户点过的那个页面上完成，并记成这个网站允许。之后换页只在新页已经处于焦点时再打开麦克风。若用户选的是每次都询问，自动切换会反复弹授权，不能把这种选择当成已经允许。

自动切换按当前实现：

1. 页获得焦点、可见变化，或开合助手，就告诉 Worker。
2. Worker 重选唤醒页：流式或已有麦克风占用时不选唤醒页；焦点页开过助手且可见时选这一页；焦点页没开过助手时不选；都没有焦点时选最近见过的开过助手的可见页。
3. 按住说话或流式要麦时向 Worker 申请。已被占用则拒绝。没有先放再拿的回执。
4. 各页看到自己不再是占用者时自己停麦。换页后话题从本机 IndexedDB 读，Worker 不记话题。

- 唤醒的选举：已经打开过助手的页才参加。焦点页开过助手时由这一页听。焦点页没开过助手时不听。该页关掉、隐藏或失焦后停麦。都没有焦点时，交给最近一次开过助手且仍可见的页。没开过助手的页不听。
- 流式开着时，焦点切到哪一页，麦克风就跟到那一页，这句话仍写进当前话题。话题按商户和用户保存，换页不另开一段。普通新开的业务页不自动打开助手。
- 流式开着但这一页的助手面板是收起的：顶栏按钮表示正在听。这句话和新的回复都记进当前话题，读出开关开着就照样读。用户再次打开面板时看见隐藏期间的输出，不另外弹一个空聊天。
- 麦被会议软件占用、或权限被关掉：状态行说明，不循环重试。文字仍可发。
- 按住说到一半若松开落在按钮外、或这时切走，结束这一段录音。
- 退出登录后本机这些话题不再接着用。唤醒词设置仍按账户同步，和聊天话题分开。
- 记录区在上，最新一句在底部，向上翻更早的记录。用户的话靠右，助手的说明靠左。结果卡不塞进窄气泡，单独占满面板内容宽，卡上是事实和「前往」。
- 正在听、识别中、查询中写在输入条上方的一行状态里，不做成一条假消息。流式切段转写期间显示正在识别，不先画出未定稿半句。

**面板内部（固定列、右弹页、下弹页共用一套，不分 500px 档）**

三种外壳里的排版是同一套单列，不另做全屏，也不为 500px 到 767px 再做一档。小于 768px 的下弹页比平时的手机页宽，内容仍是气泡、状态行、结果卡和输入条，直接套这套移动排版。说明文字保持短行，不拉成整张下弹页的一行。结果卡占面板内容宽。实现前用 Impeccable `layout` 收间距、结果卡内部层次、空状态和唤醒词录入，不新开视觉。

**输入条（三种用法同一条，不分成三个页面）**

- 文字框。有文字时才出现发送。
- 按住说话按钮在文字框旁，按下即听，松开发送。
- 「流式」是输入条上的开关。打开后按住说话变为持续听，再说出关闭指令或关掉开关即结束。开关不放进主导航。
- 「读出」是流式旁边的开关。CMS 和 App 都用本机语音朗读这句回复，不另计一条云端朗读费用。语音唤起或按住说话进来时默认开，手动打字进来时默认关。用户改过之后按改过的状态，直到这段聊天结束。面板收起时，开关开着仍会读。本机没有该语言的语音时，文字照常显示，不读。

界面沿用 CMS 现有 MainLayout 和 `devDesign`。文案实现前用 Impeccable `clarify` 收成简体、繁体和英文。

## App 设计（CMS 之后，[`xituan_app_merchant`](xituan_app_merchant)）

当前代码：文字助手已挂在 `MerchantAssistantHost`，可发文字、看结果卡、点前往。入口是右上角浮动按钮。会话只在内存。宽度 ≥ 768 用右侧 400px 列，更窄用底部弹页。请求不带历史。没有加载更多。字段名只翻译了一部分。订阅页已有用量和加购。下面仍是语音和完整外壳的目标，按住说话、唤醒、系统快捷方式还没做。

### 1. 助手入口与 UI

界面按 Impeccable `shape` 的设计简报落地。模式是 Operate。视觉沿用现有商家 App 和 `xituan_agent/devDesign`，不另起视觉。文案在实现前再用 `clarify` 收成简体、繁体和英文短句。下面是已定的交互，不是最终文案。

**谁在用：** 店员在店里，常常一手拿着东西，用语音查一个商品、一张活动单据或一个数量，然后点进去。成功是尽快看到对的结果卡并能前往。

**主路径：** App 没有 CMS 那条 240px 主菜单，摆法和 CMS 同一套，都不用全屏页，也不因为够宽就自动打开。窗口 ≥ 1440px（1040 + 400）且用户打开助手时，当前页面留在左侧，右侧插入固定 400px 助手列；窗口再加宽，主内容跟着变宽。窗口 768px 到 1439px 用右侧 400px 弹页盖住，不加遮罩。窗口 < 768px 用底部弹页，停在顶栏下面。底部是同一条输入：文字、按住说话、流式开关。结果卡占满这一层面板的内容宽。补充说明可以晚于卡片出现。

App 只有一个实例，不用 CMS 那种一页一个话题。冷启动默认新开一段聊天，也可以改回本机保存的某一段。流式就写在这一段里。在 App 里换页面时，「这个」改指新页面，气泡仍留在当前这段，直到用户自己新开一段。

**状态：**

- 正在听：按下后立刻出现，不留空白
- 识别中、查询中：各自一句状态，部分识别文字可以先显示，但不发查询
- 一个结果：卡片先出
- 两三个候选：短列表可点，也可以说「第一个」「第二个」或接着问其中一项。选定后把叫法记到该项。只停在列表上、没有点也没有再说，不记叫法
- 未命中：一句说明，可再说一次或改打字
- 麦克风被拒绝：只留文字，并给出去系统设置打开权限的入口
- 积分不足：说清这次不能继续查，不展示编造的结果
- 词表还没准备好：查询照常进行，状态里说明这次没有名称偏向
- 唤醒词：在助手设置里录一句、核对文字、保存。未设置时不显示唤醒已开启

**不做：** 后台一直听、把半句识别结果先查出来、在候选很多时铺一长串、把叫法或译文直接展示给顾客。

功能骨架：

- 窗口 ≥ 1440px：顶栏右侧一枚助手按钮，在右侧插入固定 400px 列，主内容保持至少 1040px
- 窗口 768px 到 1439px：同一按钮打开右侧 400px 弹页，不插入列，也不新开全屏页
- 窗口 < 768px：同一按钮打开底部弹页，顶栏仍可点。不新开全屏页
- 系统快捷方式打开的也是这个面板，不另做全屏 `AssistantChat`。面板状态仍写在 [`merchant-navigation.type.ts`](xituan_app_merchant/src/navigation/merchant-navigation.type.ts) 能到达的当前页上
- 按下说话后立刻显示正在听。识别中、查询中各自有状态，用户不必等空白
- 聊天气泡：用户话术 + 助手说明 + **结果卡片**（`display`）+「前往」按钮（调 `navigation`）
- 结果卡用工具数据先显示。补充说明可以随后逐字出现，不挡住卡片
- 多个候选时给出可点选的短列表，点选后继续
- 底部：文字输入 + **按住说话**（同一 `sendMessage`）

### 2. 语音

两种模式，默认识别仍走该商户、该设备语言的词表，定稿文字进入同一 `assistant/chat`。

**按住说话（默认）：** 设备端去掉首尾静音后再上传。松开后 `POST /api/admin/ai/assistant/transcribe`，拿到最终文字再进入理解和查询。

**流式交流：** 打开助手后可切到流式。只在正在说话时建立 AWS Transcribe streaming（悉尼），这一轮结束后关闭。屏幕可以显示还在变化的部分文字。部分结果稳定程度保持偏低，商品名更不容易被过早定错。`IsPartial` 仍为 true 的文字只用于显示，理解和查询等到该段定稿。改口、重复在定稿文字上处理。说一半就停住时，用已说出的部分在当前范围内匹配；能唯一确定就继续，否则提示把这句说完。助手回复的结果卡先出。读出开关开着时，用系统语音把这句回复读出来。语音唤起或按住说话进来时读出默认开，手动打字进来时默认关。下弹页点「前往」后先收起，流式和读出可以继续；再打开时能看到收起期间的新输出。固定列和右侧弹页点「前往」都不关闭。

**打开助手：**
- 只做 **App 前台唤醒**，而且是整个 App 在前台时都听，包括正在看订单或商品的时候。命中前不把音频送到云端。保留唤醒前约 1 到 2 秒音频。不做后台持续听，也不在 App 外唤起。
- 唤醒词按 **用户账户** 保存，不按商户共用，也不按设备各存一份。同一商户的不同成员各自设定。该用户的其他设备在登录后拉取并应用该账户最新的一条。
- 设定时用户录一段自己的说法。录完转成文字给用户看，用户可改错字后保存。保存内容是确认后的说法、这段录音和更新时间。设备上的检测用确认后的说法，在本地判断；录音用来让用户设定自己要说的那句，不把原始录音当作嘈杂店里的唯一声学模板。
- 未设定唤醒词时，前台唤醒不启用，助手仍可用按住说话、文字和系统快捷方式打开。
- 个人唤醒词只在 **App 已在前台** 时由本 App 收听。这种情况下可以按账户动态设定并同步。它不负责在 App 外把应用唤起。
- 系统级入口是另一条。短语在 App 里声明成固定的一句，给整个 App 的用户用，不能换成每个账户自己录的唤醒词。iOS 的 Siri / App Shortcut、Android 的系统快捷方式都走这条固定入口。
- 另做 **系统快捷方式** 打开当前页上的助手面板，不新开全屏页。两端入口要分别配置，打开后的面板和会话逻辑共用，不是两套助手。
  - iOS：App Shortcut / Siri 短语，经现有 scheme `xituanmerchant` 或 App Intent 打开助手面板。需原生配置，Expo 用 config plugin 或现有原生工程写入。
  - Android：App Shortcut（长按图标）以及可选的系统语音入口，同样打开助手面板。需在 manifest / shortcuts 资源里声明。
- 流式进行中，说出关闭指令（如「关闭助手」/「stop assistant」，按当前语言）即结束流式，回到按住说话或关掉助手面板。
- 助手面板提供模式切换：按住说话 ↔ 流式。
- 需麦克风权限；失败则降级为仅文字。
- App 已带的 `Accept-Language` 决定 ASR 语言与回复语言。

### 3. 导航

新增薄工具（仿 [`device-push-open-order.util.ts`](xituan_app_merchant/src/utils/device-push-open-order.util.ts)）：

`merchantAssistantNavUtil.open({ screen, params, tabHint })`

映射必须与 [`merchant-navigation.type.ts`](xituan_app_merchant/src/navigation/merchant-navigation.type.ts) 一致；活动详情复用 [`merchant-activity-nav.util.ts`](xituan_app_merchant/src/utils/merchant-activity-nav.util.ts) 去重逻辑。

### 4. API 客户端

`merchant-ai-assistant.api.ts`：Bearer + `X-Merchant-Id`，与现有 [`merchant-ai.api.ts`](xituan_app_merchant/src/api/merchant-ai.api.ts) 同源鉴权。

## 文档

按 documentation 规则写入 `xituan_agent/devGuide/ai/`：

- `merchant-assistant-read-tools.md`：工具清单、envelope、`navigation` 约定、MCP 兼容说明、与 use-case AI 的边界
- 更新同目录 `README.md` 索引

## 建议落地顺序

1. Codebase 类型 + ToolRegistry 骨架 + 2～3 个工具（`get_product` / `get_activity` / `get_order`）
2. DeepSeek 一次理解调用 + `ai-assistant.service` + chat 路由 + 积分用例
3. CMS：MainLayout 助手面板、按住发语音、前台实时唤醒、流式开关，以及跳转现有 CMS 页
4. 补齐其余只读工具（订单过滤、活动商品件数、发货单/结算单）
5. 按商户维护合并后的 `zh`、`en` 产品名词表 + 闭集 link
6. 商家 App：同一 API、当前页上的助手面板（不新开全屏）、前台唤醒和系统快捷方式
7. 导出 MCP manifest；devGuide 文档（链到调研 docs）

## 风险与约束

- **幻觉**：关键数字/状态以 tool `data` 为准；结果卡用工具数据生成，模型不编造数量和状态
- **自然说法**：词表只提高按原顺序说出时的识别；顺序不同、只说一部分、同义叫法、指代上一轮，都在定稿后的本地匹配和会话状态里处理。分数接近时给可点选候选，不自动选一个
- **速度与准确度**：界面先给正在听、正在查和结果卡。查询等这一轮定稿。流式部分文字不触发查询。商品名匹配用偏低的部分结果稳定程度
- **多语言**：页顶语言决定当次识别和回复，且只能选商铺已支持的细化语言（`zh_cn`、`zh_tw`、`en`）。词表是合并后的 `zh` 和 `en`，不跟着页顶偏好建。当前商铺语言固定这三项。套餐上限在关联计划
- **权限**：工具执行必须走 merchant access；超级管理员跨店须显式 `X-Merchant-Id`
- **活动商品件数**：优先复用 dashboard/`status-stats`，避免助手侧分页硬算
- **进程重启**：长跑 npm 仍由你手动重启；改 backend 后请自行重启 `npm run dev`
