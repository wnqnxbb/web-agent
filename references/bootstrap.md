# web-agent Bootstrap 安装指南

本指南帮助你安装 web-agent 所需的全部依赖。

## 1. 安装 tavily-search skill

tavily 是主力搜索引擎，提供搜索摘要和来源链接。

### 安装 skill

```bash
npx skills add https://github.com/tavily-ai/skills --skill tavily-search
```

### 获取 API Key

1. 访问 https://app.tavily.com/home
2. 注册/登录账号
3. 在 Dashboard 中获取 API Key
4. 设置环境变量：

```bash
# 添加到 ~/.zshrc 或 ~/.bashrc
export TAVILY_API_KEY="tvly-your-api-key-here"
```

或在 Claude Code settings 中配置环境变量。

## 2. 安装 xcrawl skill

xcrawl 是补充搜索引擎，中文内容覆盖更好。

### 安装 skill

参考官方中文文档安装：https://github.com/xcrawl-api/xcrawl-skills/blob/main/README.zh-CN.md

通常命令为：

```bash
npx skills add https://github.com/xcrawl-api/xcrawl-skills --skill xcrawl
```

### 获取 API Key

1. 访问 https://dash.xcrawl.com/
2. 注册/登录账号
3. 获取 API Key
4. 设置环境变量：

```bash
export XCRAWL_API_KEY="your-xcrawl-api-key-here"
```

## 3. 安装 bb-browser

bb-browser 是浏览器自动化工具，用于需要交互、登录态或反爬场景。

### 安装 skill

```bash
npx skills add https://github.com/epiral/bb-browser --skill bb-browser
```

### 全局安装 CLI

```bash
npm install -g bb-browser
```

### 验证安装

```bash
which bb-browser
bb-browser --version
```

### 初始化登录状态（推荐）

首次使用时，为常用平台初始化登录状态，后续不用每次重新登录：

```bash
# 打开浏览器让用户手动登录
bb-browser --headed open https://www.xiaohongshu.com

# 用户手动完成登录后，保存状态
bb-browser state save xiaohongshu.json

# 微信公众号
bb-browser --headed open https://mp.weixin.qq.com
bb-browser state save wechat-mp.json

# 微博
bb-browser --headed open https://weibo.com
bb-browser state save weibo.json
```

保存的状态文件存储在 `~/.bb-browser/states/` 目录下。

## 4. 验证全部依赖

运行以下命令确认一切就绪：

```bash
# 检查 skills
npx skills list | grep -E "tavily|xcrawl|bb-browser"

# 检查 bb-browser CLI
which bb-browser

# 检查环境变量
echo "TAVILY_API_KEY: ${TAVILY_API_KEY:+已设置}"
echo "XCRAWL_API_KEY: ${XCRAWL_API_KEY:+已设置}"
```

## 5. 常见问题

### npx skills 命令不存在

确保 Node.js >= 18 已安装：

```bash
node --version
npm --version
```

### bb-browser 安装失败

尝试使用 sudo：

```bash
sudo npm install -g bb-browser
```

### Jina/defuddle 不需要安装

Jina 和 defuddle 是第三方 Web 服务，通过 curl 调用，无需本地安装：

```bash
# Jina — 将网页转为 Markdown
curl -sL "https://r.jina.ai/example.com"

# defuddle — Jina 的备用
curl -sL "https://defuddle.md/example.com"
```
