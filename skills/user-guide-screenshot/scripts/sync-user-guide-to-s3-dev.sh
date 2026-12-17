#!/usr/bin/env bash
# Copy local user-guide files that are missing on s3://xituan-dev/user_guide/.
# Orphan check compares S3 objects with user_guide/ keys cited by CMS guide pages.
set -u

ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
LOCAL="$ROOT/xituan_agent/user_guide"
PAGES="$ROOT/xituan_cms/src/pages/guides"
BUCKET="xituan-dev"
PREFIX="user_guide/"

if ! command -v aws >/dev/null 2>&1; then
  echo "aws cli 不在 PATH 里" >&2
  exit 1
fi

ENV_FILE="$ROOT/xituan_backend/.env.development"
if [ -z "${AWS_ACCESS_KEY_ID:-}" ] && [ -f "$ENV_FILE" ]; then
  AWS_ACCESS_KEY_ID="$(grep -E '^S3_KEY=' "$ENV_FILE" | head -1 | cut -d= -f2- | tr -d '\r')"
  AWS_SECRET_ACCESS_KEY="$(grep -E '^S3_SECRET_KEY=' "$ENV_FILE" | head -1 | cut -d= -f2- | tr -d '\r')"
  AWS_DEFAULT_REGION="$(grep -E '^S3_REGION=' "$ENV_FILE" | head -1 | cut -d= -f2- | tr -d '\r')"
  export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
  export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-ap-southeast-2}"
  unset AWS_PROFILE
fi

mapfile -t REFERENCED < <(grep -RhoE 'user_guide/[a-z0-9_]+/image/([a-z]{2}/)?[a-z0-9_]+\.(png|jpe?g|webp)' "$PAGES" 2>/dev/null | sort -u)

echo "说明页引用 ${#REFERENCED[@]} 个 s3 相对路径"
echo "1 检查 s3 孤儿文件"
echo "2 检查并删除 s3 孤儿文件"
read -r -p "选择 1 或 2: " CHOICE

ORPHANS=()
while IFS= read -r key; do
  [ -z "$key" ] && continue
  cited=0
  if [ "${#REFERENCED[@]}" -gt 0 ]; then
    for ref in "${REFERENCED[@]}"; do
      if [ "$ref" = "$key" ]; then
        cited=1
        break
      fi
    done
  fi
  if [ "$cited" -eq 0 ]; then
    ORPHANS+=("$key")
  fi
done < <(aws s3 ls "s3://${BUCKET}/${PREFIX}" --recursive | awk '{print $4}')

if [ "${#ORPHANS[@]}" -eq 0 ]; then
  echo "s3 dev 没有未被引用的文件"
else
  echo "s3 dev 孤儿文件:"
  printf '  %s\n' "${ORPHANS[@]}"
  if [ "$CHOICE" = "2" ]; then
    for key in "${ORPHANS[@]}"; do
      aws s3 rm "s3://${BUCKET}/${key}"
    done
  fi
fi

if [ ! -d "$LOCAL" ]; then
  echo "本地目录不存在: $LOCAL" >&2
  exit 1
fi

copied=0
while IFS= read -r -d '' file; do
  rel="${file#"$LOCAL"/}"
  key="${PREFIX}${rel}"
  if aws s3api head-object --bucket "$BUCKET" --key "$key" >/dev/null 2>&1; then
    continue
  fi
  case "$file" in
    *.png) ctype="image/png" ;;
    *.jpg|*.jpeg) ctype="image/jpeg" ;;
    *.webp) ctype="image/webp" ;;
    *) ctype="application/octet-stream" ;;
  esac
  if aws s3 cp "$file" "s3://${BUCKET}/${key}" --content-type "$ctype"; then
    copied=$((copied + 1))
  fi
done < <(find "$LOCAL" -type f -print0)

echo "已复制 ${copied} 个本地新文件到 s3://${BUCKET}/${PREFIX}"
