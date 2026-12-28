#!/usr/bin/env bash
# Cloudflare Pages 一键部署脚本
#
# 用法:
#   ./deploy.sh                # 部署到生产分支 main
#   ./deploy.sh dev            # 部署到指定分支（预览环境）
#   PROJECT=my-app ./deploy.sh # 覆盖项目名（默认取 wrangler.toml 中的 name）
#
# 前置条件:
#   1. 已安装 pnpm 与 curl
#   2. wrangler.toml 中 kv_namespaces 的 id / preview_id 已替换为真实 KV 命名空间 ID
#      （创建方式: pnpm exec wrangler kv namespace create <名称>）
#   3. 首次运行会自动打开浏览器完成 Cloudflare 授权
set -euo pipefail
cd "$(dirname "$0")"

BRANCH="${1:-main}"
PROJECT="${PROJECT:-$(grep -E '^name\s*=' wrangler.toml | head -1 | sed -E 's/.*"(.*)".*/\1/')}"

if [ -z "$PROJECT" ]; then
  echo "!! 无法从 wrangler.toml 解析项目名，请用 PROJECT=<项目名> ./deploy.sh 指定"
  exit 1
fi

# KV 占位符检查
if grep -q "替换为" wrangler.toml; then
  echo "!! wrangler.toml 中 KV 命名空间 ID 仍是占位符，请先创建并填入真实 ID："
  echo "   pnpm exec wrangler kv namespace create ${PROJECT}"
  echo "   pnpm exec wrangler kv namespace create ${PROJECT}-preview"
  exit 1
fi

# 依赖检查
if [ ! -d node_modules ]; then
  echo "==> 安装依赖..."
  pnpm install
fi

# 登录检查
if pnpm exec wrangler whoami 2>/dev/null | grep -q "not authenticated"; then
  echo "==> 未登录 Cloudflare，打开浏览器授权..."
  pnpm exec wrangler login
fi

# 项目不存在则自动创建（生产分支设为 main）
if ! pnpm exec wrangler pages project list 2>/dev/null | grep -qw "$PROJECT"; then
  echo "==> 项目 ${PROJECT} 不存在，自动创建..."
  pnpm exec wrangler pages project create "$PROJECT" --production-branch main
fi

# 部署（KV 绑定由 wrangler.toml 提供，随部署生效）
echo "==> 部署 ${PROJECT} (branch: ${BRANCH})..."
pnpm exec wrangler pages deploy public \
  --project-name "$PROJECT" \
  --branch "$BRANCH" \
  --commit-dirty=true

echo ""
echo "==> 部署完成: https://${PROJECT}.pages.dev"
echo "    KV 配置接口: https://${PROJECT}.pages.dev/{uuid}/config （GET 查看 / POST 保存 / DELETE 清空）"