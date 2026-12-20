---
name: Assistant model command loop
overview: 【completed 2026-12-15】现有订单、商品、活动、单据 API 不改。用户原话先由模型拆成标准动作请求，运行器只拿这份请求调现有读接口，再收成标准动作结果交回模型，由模型写成前端已有卡片能显示的结构。后续列表条数、历史裁剪和 ask 回答以 merchant_ai_mcp 的 2026-12-20 反馈为准。
todos:
  - id: action-contract
    content: 在助手域定义标准动作请求与标准动作结果，附带信息用同一份上下文信封。ASR 只出文字，不参与匹配
    status: completed
  - id: runner
    content: 运行器只校验标准入参并调用现有只读工具，不改领域服务
    status: completed
  - id: chat-loop
    content: chat() 改为解析、执行、必要时放宽一次、再展示，拿掉语言关键字短路
    status: completed
  - id: display-compat
    content: 普通命中只出卡片。仅在没查到或要用户选择时调展示模型写一句问话。枚举和字段走 i18n
    status: completed
  - id: chat-history
    content: 解析模型带上当前话题最近 6 对对话，总字数 2 万以内，从最老的一对丢。放宽和写问话不带这段历史
    status: completed
isProject: false
---

# 助手交互：两段模型，中间一份标准动作

## 原则

现有领域 API 不大动。订单、商品、活动、发货单、结算单仍走现在的只读服务。

用户原话不按语言做关键字分流。第一段模型只负责听懂，输出标准动作请求。运行器拿这份请求调用现有读接口，并把领域结果收成标准动作结果。数量、状态、id 只来自运行器，不来自模型。

已确认：查到了就只显示卡片，不再为普通命中调展示模型。只有没查到，或放宽后要请用户在几条结果里选一个时，才调展示模型写那句话。卡片上的字段和枚举仍走界面文案。

已确认：模型本身不保留会话。连贯靠每次把当前话题里已保存的历史和新的一句一起送去解析。浏览器里的话题、`sessionId` 和重新打开后的列表保持现状，历史从这份本地记录带出。这一轮不在服务端另存一份对话。

## 层

四层只在助手域里衔接。领域服务不认识模型，前端不认识标准动作。

```mermaid
flowchart TD
  audio[Microphone] --> asr[AwsTranscribe]
  typed[TypedText] --> edge[AssistantEdge]
  asr --> edge
  edge --> ctx[ContextEnvelope]
  topic[LocalTopic] --> history[RecentSixPairs]
  history --> parseModel[ParseModel]
  ctx --> parseModel
  parseModel --> actionReq[StandardActionRequest]
  actionReq --> runner[ActionRunner]
  runner --> names[ClosedSetNameMatch]
  runner --> domain[ExistingReadApis]
  domain --> runner
  runner --> actionRes[StandardActionResult]
  actionRes --> empty{Empty}
  empty -->|yes| parseModel
  empty -->|no| displayModel[DisplayModel]
  actionRes --> displayModel
  displayModel --> view[ExistingChatResponse]
  view --> client[CmsCards]
```

- 语音识别：现有 [`AiAssistantTranscribeService`](xituan_backend/src/domains/ai/services/ai-assistant-transcribe.service.ts)（AWS Transcribe，悉尼）。它只把音频变成一句文字，接口仍是 `POST /api/admin/ai/assistant/transcribe`，返回 `{ text }`。不在这里对产品名，也不选命令。打字和语音在这一步之后是同一句原话。
- 边缘层：现有 `POST /api/admin/ai/assistant/chat`。鉴权、额度和会话留在这里。入参、出参保持 [`iAssistantChatRequest`](xituan_backend/submodules/xituan_codebase/typing_api/ai-assistant.type.ts) / `iAssistantChatResponse`，CMS 卡片和「前往」不用改协议。
- 上下文信封：把附带信息收成一份固定结构，再交给两段模型。不从原话里用关键字补这些字段。
- 标准动作：夹在两段模型与现有读接口之间。请求只描述「调哪个已支持命令、标准参数是什么」。结果只描述「查到了什么事实」。标准动作不进订单、商品等领域服务。
- 运行器：助手域里的唯一执行者。校验标准动作请求，调用现有 [`assistant-read.tools.ts`](xituan_backend/src/domains/ai/tools/assistant-read.tools.ts)。名称字段才进入闭集打分。
- 解析模型：原话加上下文加工具清单，输出标准动作请求。
- 展示模型：只在没有精确命中，或需要请用户从多条结果里选一个时调用。它只写 `replyText`。卡片字段仍由运行器填写，不经过这次模型。

一次用户发言里，运行器最多执行两次读：先精确，为空再放宽一次。放宽仍必须是工具清单里的下一条标准动作，不能发明 API。

## 语音识别和产品名匹配各在哪

先前把标准动作写成 SAR，和你说的不是一回事。你指的是语音识别，名字应是 ASR：AWS Transcribe 把声音转成文字。现有实现已经是这一步，输出只有文字和计费秒数。

预定里的产品名、活动名匹配不放在 Transcribe 里，也不在转写结果上做整句关键字扫描。位置在运行器内部，而且只吃解析模型已经放进标准动作请求的名称字符串。打出的 id 回到标准动作结果，再交给展示模型。识别偏置（例如用已接受叫法做转写词表）如果以后要做，只影响听写准不准，不决定调哪个 API。这一轮不改 Transcribe 的请求参数。

## 标准动作放在哪里

标准动作的类型放在 `xituan_codebase` 的助手 API 类型旁，和 chat 的对外响应分开。运行器与两段模型的衔接放在 `xituan_backend/src/domains/ai/`，不放进 `order`、`product`、`offer`、`partner`。

请求与结果分成两份，避免把模型想调用的参数和数据库查到的事实混在一个对象里。

标准动作请求：

- `command`：工具清单里的名字，例如 `list_recent_activities`、`get_activity`、`list_orders`
- `args`：只含该命令声明过的字段。模式用 `epOrderMode.OFFER` 或 `epOrderMode.PREORDER`，日期用 `YYYY-MM-DD`，订单状态和付款状态用现有枚举。名称是字符串，不带 id
- `constraints`：这次理解到的限定，供放宽时使用，例如只要预定、只要某一天。放宽时只能去掉限定，不能改成另一类业务对象

标准动作结果：

- `command` 与最终执行的 `args`
- `empty`：精确查询是否为空
- `broadened`：若走了放宽，写明去掉了哪条限定；没放宽则为空
- `rows`：最多 3 条。每条有已解析的 `id`、对象种类、`fields`。`fields` 的 key 稳定，值只放名称、数量、枚举，不放给用户看的句子
- `navigation`：沿用现有屏幕名和参数，供「前往」

运行器丢弃清单外的命令、枚举外的值，以及模型自编的 id。名称只交给现有闭集打分，打分不再决定要不要进入这条命令。

## 附带信息怎么标准化

附带信息不混进标准动作的 `args`。单独一份上下文信封，两段模型都只读它。语音识别的输出只作为原话进入这封信，不另带产品 id：

- `locale`：`en` / `zh_cn` / `zh_tw`，来自现有 `Accept-Language`
- `timeZone`：商户经营时区，缺省澳洲悉尼。解析模型用它理解日期，但写进标准动作请求的仍是 `YYYY-MM-DD`
- `openEntity`：当前打开对象的种类、id、模式。没有打开对象时为空，不能为了凑命令去猜一个 id
- `previousResults`：上一轮刚显示的卡片，按屏幕顺序。每条有序号、标题、类型。解析模型用序号指代，运行器把序号换成 id。模型不抄写 uuid
- `history`：当前话题里最近的对话，只交给解析模型。放宽和写问话不带这份历史
- `pendingAlias`：待认可的叫法。只有解析模型输出明确的认可命令时，运行器才写入现有叫法表

未知字段直接丢掉。前端多传的说明性文字不能变成查询条件。

历史的裁剪：

- 只取当前话题，最多 6 对。一对是用户原话，加上当时的卡片序号、标题和类型。每一对里的卡片从 1 重新编号。「第二个」指上一对里的第 2 张。更早的一对要同时给出那一对的序号
- 6 对加在一起不超过 2 万字。超出时从最老的一对整对丢掉。新的这一句始终整句保留，不占这 6 对，也不从它身上截
- 最老的几对丢掉之后仍超过 2 万字，才从剩下最老的那一对开头截
- 历史里不放库存、订单数、金额。这些以运行器当场查到的为准
- 系统提示保持固定并放在消息最前，历史放在后面，便于同一前缀走缓存

## 现在哪里违反了原则

关键字短路已经从 `chat()` 拿掉。解析模型现在带上当前话题最近 6 对对话。`sessionId` 仍只在浏览器里标识这一串，后端不保存对话。

## 衔接和兼容

统一规则：

- 领域服务的入参和返回不改。运行器是唯一适配处，把标准动作请求收成现有工具函数已经接受的参数，再把现有工具结果收成标准动作结果
- 对外 chat 响应不改形状。普通命中时 `replyText` 为空，卡片由运行器写 `display.fields` 和 `navigation`。CMS 继续用字段 key 做 i18n。枚举值也走文案，卡片上不再直接显示 `OFFER`
- 需要引导时，展示模型只拿到标准动作结果里的行、字段 key，以及这些 key 和枚举在当前语言下的标签。它只写那句问话，不能新增数量或状态
- 精确结果为空时，解析模型只许选一条更宽命令。运行器执行后，卡片照常给出，展示模型补一句选择问话
- 工具清单 [`ASSISTANT_TOOL_MANIFEST`](xituan_backend/src/domains/ai/tools/assistant-tool-registry.ts) 是命令全集。`list_recent_activities` 补进这份清单，聊天和以后的 `tools/call` 用同一套名字和参数。`tools/call` 仍只接受运行器已经解析好的 id，不接受名称和日期

## 实现时拿掉的前门

日期、订单状态话术、活动词、叫法认可词已不再做语言匹配，改由解析模型输出标准动作。闭集打分留在运行器内，只吃标准动作请求里的名称字符串。语音转写不调用打分。

历史已接上：CMS 从当前话题取出最近 6 对，按上面的字数规则裁好，跟新的一句一起交给解析。运行器只接受上下文里出现过的序号，再换成 id。

## 不在这一轮扩大的范围

不改订单、商品、活动、单据服务的对外行为。账本、写操作、商家 App 语音和唤醒不动。CMS 仍消费现有 chat 响应。

## 后续

2026-12-16 起列表改为每页至少 20 条，名称分不清仍最多 3 条。2026-12-17 起一次最多 40 轮，近 6 轮结构化，更早收成不超过 2000 字笔记。有 `ask` 时，命中后仍会再写一句资料回答。当前实现见 [merchant_ai_mcp_7610532e.plan.md](../plans_planned/merchant_ai_mcp_7610532e.plan.md) 的 2026-12-20 反馈。

