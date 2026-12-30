---
name: help-article-writing
description: >-
  Writes and updates Xituan help-article JSON for CMS guides and assistant
  retrieval. Use when drafting or revising 使用说明, help JSON, help_local
  articles, embedding queries, guide screenshots, or merchant how-to copy.
---

# Help article writing

Help JSON is the source for both CMS 使用说明 pages and assistant retrieval. Write one article per business object. Phase-1 locale is `zh_cn`. Local drafts live in `xituan_agent/help_local/`. Upload with `NODE_ENV=development npx ts-node scripts/help-article.ts push zh_cn <articleId>` from `xituan_backend` only when the article is ready.

## Display copy and retrieval questions

CMS shows the title, summary, body, steps, path, and screenshots. It does not show `queries`.

- Put merchant-facing explanation in `body` and `steps`. Write what the merchant needs to see: what the control does, when it is blocked, and what to do next.
- Put spoken questions in `queries` only. Typical lines are 「怎么……」「……在哪」「……什么意思」. These lines are embedded for vector search. Do not repeat them at the start of `body`.
- Keep `queries` specific to that section. Do not copy the same question onto every section.
- `searchText` concatenates article title + section title, then title, body, steps, and `queries`. `summary`, `path`, and `images` are not embedded.

## What to explain

根据该对象相关的 devGuide、skill 和实际代码，瞄准商户使用时真正容易困惑的点进行解释说明指导。

Read the matching skill or devGuide, then confirm labels, required fields, disabled options, and save errors in the current CMS or app code. Do not invent a button, status, or limit.

Cover the points that stop a merchant mid-task, for example a required prior object, a special value such as stock `-1`, a status that cannot be chosen by hand, or a switch that fails until another field is filled. Skip internal table names, API paths, and permission codes.

## Section shape

- One section, one intent. Split two actions when a combined section misses a colloquial question.
- Section titles are the action: `新建产品`, not `新建`.
- Body starts with the conclusion, then the confusing rule. Use real UI labels in quotes.
- Do not open every section with the same navigation sentence. That belongs in the open-page section.
- Steps are ordered actions. They are instructions, not questions.
- Overview sections say what the object is for and the usual order. Do not paste every later step into the overview.

## Screenshots

对于冗长的操作，某些不容易 follow 的点如果是关于界面的，可以添加合适的截图进去。

- Capture light mode. Default width 500px. Do not scale a narrower panel up to 500.
- Follow `.cursor/skills/user-guide-screenshot/SKILL.md` capture rules: 500px mobile responsive viewport, `deviceScaleFactor: 1`, PNG width equals CSS width. Do not shrink a desktop screenshot to 500.
- Save under `xituan_agent/help_local/<locale>/<articleId>/image/zh/` and reference `help/<locale>/<articleId>/image/zh/<name>_<6digits>.png`.
- Add a shot when the merchant must find a control, read a disabled status, or fill a field whose meaning is not obvious from the label. Do not screenshot every section.

## Acceptance

After push and local index sync, check standard, colloquial, and nearby-object questions against the 0.45 cosine cutoff. A miss is fixed in that section's title, body, or `queries`, not by raising the threshold.
