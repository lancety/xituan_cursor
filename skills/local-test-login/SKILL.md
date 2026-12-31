---
name: local-test-login
description: >-
  Logs in to the local CMS and Site with the AI test account for browser testing:
  where the credentials live, login URLs, where each app keeps its token, and how
  to check the API as merchant or customer. Use when testing a page in the
  browser, when a local login has expired, or when the user mentions 测试账号,
  登录测试, 页面实测, AI_TEST_CMS or AI_TEST_SITE.
---

# Local test login

For localhost only. Never use these credentials on, or point these steps at, production or demo.

## Credentials

They are in `xituan_backend/.env.development` (gitignored):

| App | Username | Password |
|-----|----------|----------|
| CMS (merchant) | `AI_TEST_CMS_USERNAME` | `AI_TEST_CMS_PASSWORD` |
| Site (customer) | `AI_TEST_SITE_USERNAME` | `AI_TEST_SITE_PASSWORD` |

Read only these lines. The file also holds real service secrets, so do not open the whole file:

```bash
rg "^AI_TEST_" xituan_backend/.env.development
```

- Never write the values into a skill, doc, source file, test, commit message, or chat reply. Use the variable names.
- If a value is empty or login is rejected, ask the user. Do not reset a password, create an account, or sign a token yourself.
- There is no Platform (`:3020`) test account. Ask the user if a test needs one.

## Before login

| App | URL |
|-----|-----|
| Backend | `http://localhost:3050` |
| CMS | `http://localhost:3010/login?redirect=%2Forders` |
| Site | `http://localhost:3005/zh_cn/login` |

Check that the ports answer with `curl`. If one is down, ask the user to start it. Do not run `npm run dev` yourself.

## Log in

Use the `cursor-ide-browser` tools:

1. Open the target page first. The session may still be valid; log in only when it redirects to `/login`.
2. Open the login URL. The first load compiles, so wait until `input[type=password]` exists.
3. Take a snapshot, then fill 邮箱或用户名 and 密码.
4. Click the second 登录 button, the submit button. The first one is the tab.
5. Wait until the path no longer contains `login`.

CMS can land on `/settings?settingsIncomplete=1` instead of the redirect target. Login still worked; open the target page again.

If a tool reports a stale ref, take a new snapshot. If filling an Ant Design input still fails, use `Runtime.evaluate`: set the value with the native `value` setter, dispatch a bubbling `input` event, then click the button.

## Call the API from the page

Use `Runtime.evaluate` in the logged-in tab, so the token stays in the browser. Do not return or print it.

| App | Token | Other header |
|-----|-------|--------------|
| CMS | `localStorage.accessToken` | `X-Merchant-Id: localStorage.merchantId` |
| Site | `JSON.parse(localStorage.xituan_auth).token` | none for `/api/orders/*` |

Take the API host from the page's own requests (`performance.getEntriesByType('resource')`). It comes from `NEXT_PUBLIC_API_URL` and may be a LAN address.

A check that a field is hidden from customers counts only when the response is 200 and contains the expected record. A 401 proves nothing.

## Test data

- Keep existing test data. Put back any value you changed for a test.
- To test both sides of one order, compare the order's `userId` with the logged-in user's ID. The same account can be both merchant staff and the customer.
- Do not send emails or messages, take payments, or issue refunds unless the user asked for that test.
