---
name: user-guide-screenshot
description: >-
  Captures light-mode screenshots for CMS user-guide pages, stores them under
  xituan_agent/user_guide with the same layout as S3 user_guide/, and syncs
  that folder to the dev bucket. Use when adding or updating 使用说明 screenshots,
  user_guide image paths, or the local-to-S3-dev sync.
---

# User guide screenshots

Light-mode interface shots for CMS 使用说明 pages. Do not upload to S3 unless the user asks to run the sync. Do not copy dev to prod unless the user asks to deploy.

## Page

Every 使用说明 page has a table of contents after the title card. The contents are a jump strip. They are not another topic section.

- Do not put the contents inside the title card, and do not wrap them in the Card used for a topic section.
- Do not give the contents a section heading or a numbered body list. A short label plus inline links is enough. The label is the existing `tocTitle` string.
- Use the shared class `cms-guide-toc` so the strip stays visually distinct from topic sections.
- Each link jumps to that section's stable `id`. Set `scroll-margin-top` on the section so the sticky CMS header does not cover the heading.

The AI assistant 支持功能 section explains two kinds of utterance. Both are understood by the model. Do not present them as phrases the merchant must memorize or say exactly.

- 具体指令: one sentence on what it means and how it works, then a few example questions.
- 宽泛指令: one sentence on what it means and how it works, then a few example questions.

Examples only show a way to ask. They are not required wording, and they only illustrate lookups the runner actually supports. Do not show an internal command id.

## Capture

- Theme is light (`data-theme=light`). Switch before shooting.
- Default image width is **500px**. Use a narrower width when the UI is narrower (the assistant column is about 400–490px). Do not scale up to 500.
- Height follows the content. No fixed height. A long region may be several images stacked in the page, in reading order.
- Capture at CSS pixel size. If the PNG is wider than 500px because of device pixel ratio, scale it down so width is `min(cssWidth, 500)`.
- Filename: lowercase content name, underscore separators, then `_{6 digits}`. Example: `assistant_panel_184726.png`. No `_w` size variant.
- Save under the agent repo, gitignored, matching the S3 key. The folder after `image` is the shot set, not the CMS locale code:

```
xituan_agent/user_guide/<menu_slug>/image/<shot>/<name>_<6digits>.png
```

`<menu_slug>` is the 使用说明 submenu in lowercase with underscores. AI 助理 is `ai_assistant`. The `image` folder is only for screenshots; other help files stay beside it later.

`<shot>` is `zh` or `en`. Pick it with `cmsGuideImageUtil.shotLocale`, which calls `multilingualUtil.getLanguageVariants`. A language whose variants include `zh_cn` or `zh_tw` uses `zh`. English, Japanese, Korean, and any language not added yet use `en`. Add another shot folder only when that language has its own screenshots.

Shots published before this split have no shot folder. The two AI assistant images are Chinese and stay at `user_guide/ai_assistant/image/<name>_<6digits>.png`. They are the `zh` set. A recapture replaces that key with `image/zh/<name>_<6digits>.png`. Do not show a `zh` file on an `en` page.

## Page reference

The guide page stores one S3 key per shot set, then displays the key for the current UI language with `cmsImageUtil.getContentUrl`. Do not prepend a host in the source. Omit the image when that shot set has no file.

```tsx
const shot = cmsGuideImageUtil.shotLocale(language);
const imagePath = GUIDE_IMAGES[section]?.[shot];
```

Those literals are the checklist for the sync script: referenced keys must match objects under `s3://xituan-dev/user_guide/`. Extra S3 objects are orphans. Missing objects are uploaded from the local folder.

## Sync to S3 dev

Run only when the user asks:

```bash
bash .cursor/skills/user-guide-screenshot/scripts/sync-user-guide-to-s3-dev.sh
```

The script asks:

1. 检查 s3 孤儿文件
2. 检查并删除 s3 孤儿文件

After that choice, it copies local files that are not already in `s3://xituan-dev/user_guide/`. It does not overwrite an existing key.

Bucket: `xituan-dev`. Prefix: `user_guide/`. Credentials come from `xituan_backend/.env.development` (`S3_KEY` / `S3_SECRET_KEY` / `S3_REGION`) when `AWS_ACCESS_KEY_ID` is not already set. The default `lancety` profile cannot write this bucket.

## Prod

When the user asks to publish guides to production, copy the dev prefix onto the prod bucket. Do not delete prod objects from this step.

```bash
aws s3 sync s3://xituan-dev/user_guide/ s3://xituan/user_guide/
```
