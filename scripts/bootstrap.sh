#!/usr/bin/env bash
# web-agent bootstrap: 检查并安装所有依赖
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ok() { echo -e "${GREEN}[OK]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
fail() { echo -e "${RED}[FAIL]${NC} $1"; }

echo "=== web-agent 依赖检查 ==="
echo ""

READY=true

# 1. Node.js
if command -v node &>/dev/null; then
  ok "Node.js $(node --version)"
else
  fail "Node.js 未安装（需要 >= 18）"
  READY=false
fi

# 2. tavily-search skill
if npx skills list 2>/dev/null | grep -qi "tavily"; then
  ok "tavily-search skill 已安装"
else
  warn "tavily-search skill 未安装"
  echo "    安装: npx skills add https://github.com/tavily-ai/skills --skill tavily-search"
  READY=false
fi

# 3. xcrawl skill
if npx skills list 2>/dev/null | grep -qi "xcrawl"; then
  ok "xcrawl skill 已安装"
else
  warn "xcrawl skill 未安装"
  echo "    参考: https://github.com/xcrawl-api/xcrawl-skills/blob/main/README.zh-CN.md"
  READY=false
fi

# 4. bb-browser
if command -v bb-browser &>/dev/null; then
  ok "bb-browser $(bb-browser --version 2>/dev/null || echo '已安装')"
else
  warn "bb-browser 未安装"
  echo "    安装 skill: npx skills add https://github.com/epiral/bb-browser --skill bb-browser"
  echo "    安装 CLI:   npm install -g bb-browser"
  READY=false
fi

# 5. TAVILY_API_KEY
if [ -n "${TAVILY_API_KEY:-}" ]; then
  ok "TAVILY_API_KEY 已设置"
else
  warn "TAVILY_API_KEY 未设置"
  echo "    获取: https://app.tavily.com/home"
  echo "    设置: export TAVILY_API_KEY=\"tvly-your-key\""
  READY=false
fi

# 6. XCRAWL_API_KEY
if [ -n "${XCRAWL_API_KEY:-}" ]; then
  ok "XCRAWL_API_KEY 已设置"
else
  warn "XCRAWL_API_KEY 未设置"
  echo "    获取: https://dash.xcrawl.com/"
  echo "    设置: export XCRAWL_API_KEY=\"your-key\""
  READY=false
fi

# 7. Jina/defuddle (网络服务，只检查可达性)
if curl -s --max-time 5 "https://r.jina.ai/" &>/dev/null; then
  ok "Jina (r.jina.ai) 可达"
else
  warn "Jina (r.jina.ai) 不可达（可能是网络问题，非必须）"
fi

echo ""
if [ "$READY" = true ]; then
  echo -e "${GREEN}=== 所有依赖就绪！web-agent 可以正常使用 ===${NC}"
else
  echo -e "${YELLOW}=== 部分依赖缺失，请按上述提示完成安装 ===${NC}"
  exit 1
fi
