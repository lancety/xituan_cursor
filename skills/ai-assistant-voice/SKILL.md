---
name: ai-assistant-voice
description: >-
  CMS and merchant App assistant voice: hold-to-talk, streaming, wake listen,
  TTS barge-in, and status text. Use when changing assistant microphone,
  wake word, stream conversation, read-aloud interrupt, or voice composer UI.
  App currently does not listen for a wake word; CMS still does.
---

# 助理语音

改 CMS 或商家 App 的唤醒、按住说话、流式、读出打断、语音栏或状态提示时用本 skill。

调查稿：`xituan_agent/docs/ai-assistant-voice-flow-and-barge-in.md`。权威流程图尚未迁到 devGuide 前，以本 skill 和当前代码为准。

## CMS 与商家 App 的区别

两端不要互相照搬开麦策略。

| 项目 | CMS | 商家 App |
|---|---|---|
| 唤醒词激活 | 做。已保存唤醒词且有三遍录音后，打开过助手的标签页会本机听唤醒词 | 暂时不做。不要启动唤醒监听 |
| 平时麦克风 | 唤醒待机时开麦，只比对唤醒词，不转写普通说话 | 平时不开麦 |
| 何时开始听对话 | 唤醒命中，或用户手动开流式，或按住说话 | 只有用户按住说话，或手动打开流式会话 |
| 流式结束后 | 回到唤醒待机，继续听唤醒词 | 停麦。不要回到唤醒待机 |
| 唤醒设置 | 更多页可设置唤醒词 | 更多页暂时不提供唤醒词设置 |
| 唤醒待机提示 | 可显示「说「唤醒词」即可流式对话。」 | 不要显示唤醒待机句，也不要显示「已唤醒，请说」 |

商家 App 开关在 `xituan_app_merchant/src/utils/merchant-assistant-voice.ts` 的 `WAKE_LISTEN_ENABLED`。当前必须保持 `false`。不要在 App 启动、打开助理、回到前台、关掉流式后调用唤醒监听。

CMS 唤醒仍走 `xituan_cms/src/components/assistant/cms-assistant-voice.ts`。不要因为 App 关掉唤醒，就把 CMS 的唤醒监听一起关掉。

账户上的唤醒词仍给 CMS 用。App 暂时不读、不录、不听。

## 两端仍应对齐的

- 流式打开后采集不停，包括读出期间。
- 读出时用户开口：立刻停读出，保留该句，转写后再分流。关闭流式 / 关闭助手 / stop 则关流式；有效问句提交；听不清不提交。
- 输入栏上方同一时刻只显示一行提示。
- 按住说话仅在非流式时可用。

## 改代码时

- [ ] 先确认改的是 CMS 还是商家 App，开麦策略按上表，不要混用
- [ ] App：`WAKE_LISTEN_ENABLED` 仍为 `false`，除非用户明确要求恢复唤醒
- [ ] App：关掉流式或空闲退出后麦克风已停
- [ ] CMS：关掉流式后仍可回到唤醒待机
- [ ] 状态条没有叠成两行
