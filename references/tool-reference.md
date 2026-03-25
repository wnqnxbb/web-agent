# web-agent 工具详细参考

## tavily-search

### 概述
基于 AI 的搜索引擎，返回结构化搜索结果，包含摘要和来源链接。

### 使用方式
通过已安装的 tavily-search skill 调用。具体参数参考 tavily-search skill 文档。

### 最佳实践
- 搜索词要具体，包含关键实体名、年份、数字
- 中英文各搜一组以扩大覆盖面
- 利用返回的 URL 列表定位一手来源

---

## xcrawl

### 概述
补充搜索引擎，中文内容覆盖可能优于 tavily。

### 使用方式
通过已安装的 xcrawl skill 调用。具体参数参考 xcrawl skill 文档。

### 最佳实践
- 在 tavily 结果不理想时作为补充
- 中文搜索场景优先尝试

---

## curl

### 概述
获取页面原始 HTML，适合需要结构化数据的场景。

### 推荐用法

```bash
# 基本抓取（跟随重定向，静默模式）
curl -sL "URL"

# 带 User-Agent（减少被拒概率）
curl -sL \
  -H "User-Agent: Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" \
  "URL"

# 只获取 HTTP 头
curl -sI "URL"

# 设置超时（10秒连接，30秒总计）
curl -sL --connect-timeout 10 --max-time 30 "URL"

# 保存到文件
curl -sL -o output.html "URL"
```

### 参数说明
- `-s`：静默模式，不显示进度
- `-L`：跟随重定向（重要！很多 URL 会 301/302）
- `-H`：自定义请求头
- `-I`：只获取 HTTP 头
- `-o`：输出到文件
- `--connect-timeout`：连接超时
- `--max-time`：总超时

---

## Jina

### 概述
第三方 Web 服务，将网页转为 Markdown 格式，大幅节省 token。

### 调用方式

URL 前加 `r.jina.ai/` 前缀，**去掉原 URL 的 http/https 前缀**：

```bash
# 正确写法
curl -sL "https://r.jina.ai/example.com/article"
curl -sL "https://r.jina.ai/docs.python.org/3/library/json.html"

# 错误写法 — 不要保留 http 前缀
curl -sL "https://r.jina.ai/https://example.com/article"
```

### 限制
- **20 RPM**（每分钟 20 次请求）
- 超限时会返回 429 错误，此时切换到 defuddle

### 适用场景
- 文章、博客、新闻报道
- 技术文档、API 文档
- PDF 文件
- 论坛帖子、问答页面

### 不适用场景
- 数据面板、仪表盘
- 商品详情页（可能提取到错误区块）
- 需要 meta/JSON-LD 等结构化元数据的场景
- 需要完整 DOM 结构的场景

---

## defuddle

### 概述
Jina 的备用方案，功能类似，在 Jina 限流时使用。

### 调用方式

```bash
curl -sL "https://defuddle.md/example.com/article"
```

规则同 Jina：URL 前加前缀，去掉 http/https。

---

## bb-browser

### 概述
基于 Playwright 的浏览器自动化 CLI，用于需要真实浏览器环境的场景。

### 完整命令参考

#### 导航

```bash
bb-browser open <url>                # 打开页面
bb-browser open <url> --wait networkidle  # 打开并等待网络空闲
bb-browser close                     # 关闭浏览器
```

#### 快照（获取页面元素引用）

```bash
bb-browser snapshot -i               # 交互元素快照（推荐）
bb-browser snapshot -i -C            # 包含 cursor-interactive 元素
bb-browser snapshot -s "#selector"   # 限定 CSS 选择器范围
bb-browser snapshot -i --json        # JSON 格式输出
```

#### 交互（使用 @ref 引用）

```bash
bb-browser click @e1                 # 点击
bb-browser click @e1 --new-tab       # 新标签页打开
bb-browser fill @e2 "text"           # 清空并输入
bb-browser type @e2 "text"           # 追加输入（不清空）
bb-browser select @e1 "option"       # 下拉选择
bb-browser check @e1                 # 勾选复选框
bb-browser press Enter               # 按键
bb-browser keyboard type "text"      # 在当前焦点输入
bb-browser scroll down 500           # 向下滚动
bb-browser scroll down 500 --selector "div.content"  # 容器内滚动
```

#### 获取信息

```bash
bb-browser get text @e1              # 元素文本
bb-browser get url                   # 当前 URL
bb-browser get title                 # 页面标题
bb-browser get text body > page.txt  # 全页文本导出
```

#### 等待

```bash
bb-browser wait @e1                  # 等待元素出现
bb-browser wait --load networkidle   # 等待网络空闲
bb-browser wait --url "**/page"      # 等待 URL 匹配
bb-browser wait --fn "document.readyState === 'complete'"  # JS 条件
bb-browser wait 2000                 # 等待毫秒数
```

#### 截图与导出

```bash
bb-browser screenshot                # 截图到临时目录
bb-browser screenshot output.png     # 截图到指定路径
bb-browser screenshot --full         # 全页截图
bb-browser screenshot --annotate     # 带编号标注的截图
bb-browser pdf output.pdf            # 导出 PDF
```

#### 下载

```bash
bb-browser download @e1 ./file.pdf   # 点击元素触发下载
bb-browser wait --download ./out.zip # 等待下载完成
```

#### Session 管理

```bash
# 命名 session（自动持久化 cookies 和 localStorage）
bb-browser --session-name myapp open <url>

# 手动保存/加载状态
bb-browser state save auth.json
bb-browser state load auth.json

# 查看已保存的状态
bb-browser state list
bb-browser state clear myapp

# 并行 session
bb-browser --session site1 open <url1>
bb-browser --session site2 open <url2>
```

#### 认证（Auth Vault）

```bash
# 保存凭据（推荐 stdin 方式避免 shell 历史记录泄露）
echo "pass" | bb-browser auth save github --url https://github.com/login --username user --password-stdin

# 使用已保存的凭据登录
bb-browser auth login github

# 管理凭据
bb-browser auth list
bb-browser auth show github
bb-browser auth delete github
```

#### JavaScript 执行

```bash
# 简单表达式
bb-browser eval 'document.title'

# 复杂 JS：用 heredoc 避免 shell 转义问题
bb-browser eval --stdin <<'EVALEOF'
JSON.stringify(
  Array.from(document.querySelectorAll("a")).map(a => ({text: a.textContent, href: a.href}))
)
EVALEOF
```

#### 命令链式调用

```bash
# 多个命令可以用 && 串联
bb-browser open https://example.com && bb-browser wait --load networkidle && bb-browser snapshot -i
```

### 调试模式

```bash
# 有头模式（可视化浏览器窗口）
bb-browser --headed open <url>

# 高亮元素
bb-browser highlight @e1

# 录屏
bb-browser record start demo.webm
```

### 常见平台操作模式

#### 小红书
```bash
bb-browser state load xiaohongshu.json  # 加载登录态
bb-browser open "https://www.xiaohongshu.com/search_result?keyword=关键词"
bb-browser wait --load networkidle
bb-browser snapshot -i
```

#### 微信公众号
```bash
bb-browser state load wechat-mp.json
bb-browser open "https://mp.weixin.qq.com"
bb-browser wait --load networkidle
bb-browser snapshot -i
```
