---
name: metadata-category-inheritance
description: >-
  Merchant category ownership versus platform binding, and metadata inheritance
  from the binding root only. Use when changing categories, binding_status,
  platform_domain_id, platform_category_id, parent cascade, metadata scope
  MERCHANT_PARENT_CATEGORY or MERCHANT_SUB_CATEGORY, migration tasks that touch
  binding status, unbind schema copy, or effective metadata merge. Also use when
  the user mentions 分类归属, 平台绑定, 商户父分类, 绑定状态, or metadata 继承.
---

# Metadata category inheritance

Full rules: [`xituan_agent/devGuide/metadata-category-ownership-binding.md`](../../../xituan_agent/devGuide/metadata-category-ownership-binding.md).

A row **owns a platform binding** only when `parent_id` is null and `platform_domain_id` or `platform_category_id` is set. Call that row the binding root. Effective schema walks `parent_id` to that root and reads platform ids only there.

## Do not

- Treat `binding_status <> UNBOUND` as “platform bound”. Migration tasks used to stamp `BOUND_MAPPED` on merchant children and leave `parent_id` unchanged.
- Treat a child’s `platform_domain_id` as a binding. Parent bind must not copy the domain id onto descendants.
- Update `binding_status` from migration create, complete, rollback, or `markCategoryBindingMapped` unless `parent_id IS NULL` and `platform_domain_id IS NOT NULL`.
- Infer the ownership radio from `binding_status`. `parent_id` wins; platform ids are checked only when there is no merchant parent.
- Run a full unbind schema copy when the save moves a binding root under a known merchant parent. Copy only merged fields whose key is absent from that parent's complete schema. Shared keys stay inherited.
- Insert unbind copies as `MERCHANT_PARENT_CATEGORY` on a category that still has `parent_id`. The editor lists `MERCHANT_SUB_CATEGORY` only; the hidden parent-scope rows collide on `(merchant_id, scope_type, scope_id, storage_key)` after a later platform bind.
- Count child rows in platform domain or platform category delete guards. Filter `parent_id IS NULL`.
- Assume a merchant child inherits the matching **platform** subcategory’s attributes. Merge uses the binding root’s platform category chain, the root’s merchant attributes, then the child’s own `MERCHANT_SUB_CATEGORY` rows.

## On bind and unbind

- Platform bind clears `parent_id` and flips that category’s attribute scope from sub to parent.
- Parent bind and parent unbind both clear descendants: `platform_domain_id`, `platform_category_id`, both bound-at clocks, and `binding_status = UNBOUND`.
- Saving “hang under merchant parent” or “no ownership” clears this row’s platform ids and sets `UNBOUND`. A binding root moving under a known parent copies only fields the parent schema does not already contain. Leaving platform with no parent still copies the full merged schema.
- `MANUAL`, `OVERLAY`, and `UNBIND_COPY` rows keep their definition, `origin_tag`, and form-rule columns when a real unbind copy runs. New platform-layer rows are `FORK_FROM_PLATFORM`, except `RETIRED` / `REPLACED` keys still in that generation, which are inserted as `UNBIND_COPY` with `platform_attribute_id`. New rows copy the effective schema's `required` and form rules (`min_chars`, `max_chars`, `pattern`, `min_value`, `max_value`, `step_value`); unset members stay null and mean no limit. Do not rewrite product jsonb. Unbind keeps the binding root's two clocks. `UNBIND_ONLY` still writes an empty binding snapshot before ids are cleared. Rebinding the same domain or platform category id as the latest snapshot keeps that clock and deletes `UNBIND_COPY` rows whose `platform_attribute_id` belongs to that source, plus every `FORK_FROM_PLATFORM` row. Do not rely on align for that delete. A different id refreshes that clock and leaves the old copies. Suppression rows stay. An unbound `UNBIND_COPY` can be deprecated by writing suppression only.
- CMS and the merchant app share the editor, migration-list, and save-confirm copy in the devGuide section 「编辑列表、迁移列表、保存提示」. Deprecation status is a state badge. Show 弃用迁移 only while the key is not suppressed; after that show 弃用回滚 to the completed task. List titles lead with the storage key. Active same-key type conflicts block save. Deprecated same-key type conflicts require `confirmDiscardDeprecatedValues`.
- A platform `RETIRED` / `REPLACED` key stays in the merged schema only when the binding-root clock (`platform_domain_bound_at` for industry/domain, `platform_category_bound_at` for the platform category chain) is strictly earlier than `template_status_at`. Keys omitted that way may remain in product jsonb and must not be deleted or rejected as unknown.

## Before finishing a change

- [ ] Binding-root predicate is the same in backend, CMS, and merchant app.
- [ ] No new write sets a child’s `platform_domain_id` or `binding_status` other than clearing them.
- [ ] Scope flip runs when `parent_id` goes from set to null or the reverse.
- [ ] Dev-only dirty rows are fixed with a one-off against `.env.development`, not a migration, unless the same bad rows exist in production.
- [ ] CMS and merchant category metadata, migration list titles, and bind/unbind confirms match the devGuide section 「编辑列表、迁移列表、保存提示」.