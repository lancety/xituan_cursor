---
name: merchant-ai-assistant
description: >-
  Merchant AI assistant read tools, chat parse, and MCP. Use when changing
  assistant prompts, the action parser, the runner, CMS assistant UI, or
  merchant customer and order queries. Never match request text with keywords
  from one language.
---

# 商户 AI 助理

规则：`.cursor/rules/merchant-ai-assistant.mdc`。行为说明：`xituan_agent/devGuide/ai/merchant-assistant-read-tools.md`。语音开麦和唤醒差异见 `.cursor/skills/ai-assistant-voice/SKILL.md`。

## 请求原文

不能用具体某种语言的关键词来过滤请求里的文本 match。

- 不要用正则、`includes` 或中英词表判断用户是不是在说「全部」「这个」「零售」。
- 解析模型按语义填写 `command`、`mode`、`allKinds`、`customerName` 等字段。服务端只读这些字段。
- 提示词描述含义，并写明任何语言都一样。不要把某种说法列成必须命中的词。
- 按 `locale` 生成的追问是回复，不是用来回头匹配下一句原文的词表。
