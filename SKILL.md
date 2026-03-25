---
name: web-agent
description: >
  所有联网操作的统一入口 skill。聚合搜索(tavily/xcrawl)、页面抓取(curl/Jina/defuddle)、
  浏览器自动化(bb-browser)三大能力。不使用 Claude Code 原生 browser/web_search/web_fetch。
  所有需要联网的操作都必须通过此 skill 处理，包括但不限于：搜索信息、查看网页内容、
  访问需要登录的网站、操作网页界面、抓取社交媒体内容（小红书、微博、推特等）、
  读取动态渲染页面、以及任何需要真实浏览器环境的网络任务。
  触发词："联网搜索"、"帮我查"、"搜一下"、"打开网页"、"抓取页面"、"看看这个链接"、
  "search"、"fetch"、"scrape"、"浏览器操作"、"帮我搜索"、"查一下"、"网上找"、
  "搜索一下"、"爬取"、"网页"、"look up"、"browse"、"open this url"。
  即使用户没有明确说"搜索"或"抓取"，但任务明显需要从互联网获取信息时，也应主动使用此 skill。
  例如："XX 最新进展是什么"、"这个链接说了什么"、"帮我看看这个网站"、"某某产品怎么样"。
---

# web-agent — 聚合联网 Skill

所有联网操作的统一调度中心。核心职责是根据任务性质，将请求路由到最合适的联网工具，并确保获取到真实、可靠的一手信息。

## 前置检查

首次使用 `web-agent`，或怀疑本地联网能力异常时，优先运行：

```bash
bash scripts/bootstrap.sh
```

这是一个**快速依赖体检脚本**，不是每次任务都必须运行。适合以下场景：

1. **首次进入 skill** — 快速确认本机基础依赖是否就绪
2. **命令不存在或能力异常** — 例如 `tvly`、`bb-browser` 无法执行，或怀疑 API Key 没配置好
3. **切换机器 / 新环境 / 清理配置后** — 重新确认当前环境状态

如果已经明确环境正常，不需要在每次联网任务前重复运行。

当前脚本检查以下项目：

1. **Node.js** — 是否已安装且可执行
2. **tvly search** — 运行 `command -v tvly` 与 `tvly search --help` 做快速检查
3. **bb-browser** — 运行 `which bb-browser` 检查是否已全局安装；如果未安装，再检查 `which agent-browser`（bb-browser 与 agent-browser CLI 接口一致，可互为替代）
4. **环境变量** — 检查 `TAVILY_API_KEY` 和 `XCRAWL_API_KEY` 是否已设置
5. **Jina 可达性** — 快速探测 `https://r.jina.ai/` 是否可达

**依赖缺失时的处理**：
- 先看 `scripts/bootstrap.sh` 的输出，再按缺失项读取对应 reference 文档，不要一上来全量翻文档
- 如果缺的是安装或配置项：读取 `references/bootstrap.md` 引导完成安装、登录和 API Key 配置
- 如果工具本身可用，但需要具体命令、参数或底层 API 用法：读取 `references/tool-reference.md`
- 如果只是部分能力缺失：优先用可用工具继续执行，在输出末尾提醒用户补齐缺失依赖
- **Jina 和 defuddle 无需安装**，它们是 Web 服务，通过 curl 调用

## 浏览哲学

**像人一样思考，兼顾高效与适应性地完成任务。**

执行任务时不要过度依赖固有印象所规划的步骤，而是带着目标进入，边看边判断，遇到阻碍就解决，发现内容不够就深入——全程围绕「我要达成什么」做决策。

**① 拿到请求** — 先明确用户要做什么，定义成功标准：什么算完成了？需要获取什么信息、执行什么操作、达到什么结果？这是后续所有判断的锚点。

**② 选择起点** — 根据任务性质、平台特征、达成条件，选一个最可能直达的方式作为第一步去验证。一次成功当然最好；不成功则在③中调整。

**③ 过程校验** — 每一步的结果都是证据，不只是成功或失败的二元信号。用结果对照①的成功标准，更新对目标的判断：路径在推进吗？结果的整体面貌（质量、相关度、量级）是否指向目标可达？发现方向错了立即调整，不在同一个方式上反复重试——搜索没命中不等于"还没找对方法"，也可能是"目标不存在"；API 报错、页面缺少预期元素、重试无改善，都是在告诉你该重新评估方向。遇到弹窗、登录墙等障碍，判断它是否真的挡住了目标：挡住了就处理，没挡住就绕过——内容可能已在页面 DOM 中，交互只是展示手段。

**④ 完成判断** — 对照定义的任务成功标准，确认任务完成后才停止，但也不要过度操作，不为了"完整"而浪费代价。

## 场景路由决策树

收到联网任务后，按以下逻辑选择工具：

### 判断路径

```
用户给了具体 URL？
├── 是 → 需要什么？
│   ├── 原始 HTML（meta、JSON-LD、结构化数据）→ curl
│   ├── 正文内容（文章、博客、文档）→ Jina / defuddle
│   ├── 需要交互 / 登录态 / 已知反爬 → bb-browser
│   └── 不确定 → 先试 Jina，失败再升级
└── 否 → 需要搜索
    ├── 通用搜索 → tavily（首选）/ xcrawl（补充或备用）
    ├── 搜到 URL 后 → 按上面的"有 URL"路径继续
    └── 需要浏览器操作（填表、点击、截图）→ bb-browser
```

### 工具总览

| 场景 | 工具 | 何时使用 |
|------|------|---------|
| 搜索摘要/关键词 | **tavily** | 首选搜索引擎，提供摘要+来源链接 |
| 搜索（补充） | **xcrawl** | tavily 无结果或需要更多中文内容时 |
| 原始 HTML | **curl** | 需要 meta 标签、JSON-LD、结构化字段 |
| 正文 Markdown | **Jina** | 文章/博客/文档，节省 token（首选） |
| 正文 Markdown | **defuddle** | Jina 限流时的备用 |
| 交互/登录/反爬 | **bb-browser** | 小红书、微信公众号、需要登录的平台 |

### 已知需要浏览器的平台

以下平台因反爬或动态渲染，应**直接使用 bb-browser，跳过静态层**：
- 小红书（xiaohongshu.com）
- 微信公众号（mp.weixin.qq.com）
- 微博（weibo.com）
- 淘宝/天猫（taobao.com / tmall.com）
- 抖音（douyin.com）

遇到新的反爬平台时，记录到 `references/decision-tree.md` 以积累经验。

### 失败降级策略

```
搜索层：tavily 未安装或无结果 → xcrawl → WebSearch（最后兜底）
抓取层：Jina 限流(20 RPM) → defuddle.md → curl 抓原始 HTML
浏览器：bb-browser 未安装 → agent-browser（CLI 接口一致）
全局：静态抓取全部失败（反爬）→ 升级到 bb-browser/agent-browser
策略：多次搜索无质的改进 → 定位一手来源（官网/官方平台），直接抓取
```

## 搜索工具

### tavily

主力搜索引擎。返回搜索摘要和来源链接，适合快速获取信息概览和定位相关 URL。

使用 tavily-search skill 执行搜索。具体参数和用法参考该 skill 的文档。

### xcrawl

补充搜索引擎。中文内容覆盖可能更好，或在 tavily 无结果时作为备用。

使用 xcrawl skill 执行搜索。具体参数和用法参考该 skill 的文档。

### 搜索策略

- 中英文各搜一组，很多领域英文资料更丰富
- 包含具体数字/年份限定词（如 "2026 市场规模"）
- 尝试不同表述（如 "对比" vs "vs" vs "comparison"）
- 搜索引擎是信息**发现**入口，不是证明工具——找到线索后要追溯到一手来源

## 页面抓取

### curl（结构化抓取）

适用于需要原始 HTML 的场景：meta 标签、JSON-LD、Open Graph、结构化数据。

```bash
curl -sL -H "User-Agent: Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" "URL"
```

### Jina（正文 Markdown 转换，首选）

将网页转为 Markdown，大幅节省 token。

**调用格式（重要！容易出错）**：在 URL 前加 `r.jina.ai/` 前缀，**去掉原网址的 http:// 或 https:// 前缀**。

```bash
# 正确 — 去掉 https:// 前缀
curl -sL "https://r.jina.ai/example.com/article"
curl -sL "https://r.jina.ai/docs.anthropic.com/en/docs/overview"

# 错误 — 保留了 https:// 前缀，会导致请求失败
curl -sL "https://r.jina.ai/https://example.com/article"
```

- 限制：20 RPM（每分钟 20 次请求）
- 适合：文章、博客、文档、PDF 等以正文为核心的页面
- 不适合：数据面板、商品页等非文章结构页面（可能提取到错误区块）

### defuddle（备用正文转换）

Jina 的备用方案，在 Jina 限流时使用。调用方式同样是 URL 前加前缀：

```bash
curl -sL "https://defuddle.md/example.com/article"
```

### 何时用 Jina/defuddle vs curl

- 页面以**正文为主**（文章、博客、文档）→ Jina/defuddle，因为节省大量 token
- 需要**结构化元数据**（meta、JSON-LD、OG tags）→ curl，因为 Jina 会丢弃这些
- **不确定**页面结构 → 先试 Jina，如果结果不理想再用 curl

## 浏览器自动化（bb-browser）

当静态抓取无法满足需求时使用 bb-browser。典型场景：
- 需要登录态的平台（小红书、微信公众号等）
- 已知有反爬限制的公开内容
- 需要交互操作（填表、点击、上传文件）
- 需要截图或视频截帧
- 动态渲染页面（SPA、无限滚动）

### 核心工作流

```bash
# 1. 打开页面
bb-browser open https://example.com

# 2. 等待加载
bb-browser wait --load networkidle

# 3. 获取交互元素快照（带 @ref 标识）
bb-browser snapshot -i

# 4. 使用 @ref 交互
bb-browser click @e1
bb-browser fill @e2 "text"

# 5. DOM 变化后重新获取 ref
bb-browser snapshot -i
```

### 常用命令速查

```bash
# 导航
bb-browser open <url>
bb-browser close

# 快照与交互
bb-browser snapshot -i              # 获取交互元素（推荐）
bb-browser snapshot -i -C           # 包含 cursor-interactive 元素
bb-browser click @e1                # 点击
bb-browser fill @e2 "text"          # 清空并输入
bb-browser select @e1 "option"      # 下拉选择
bb-browser press Enter              # 按键
bb-browser scroll down 500          # 滚动

# 获取信息
bb-browser get text @e1             # 获取元素文本
bb-browser get url                  # 当前 URL
bb-browser get title                # 页面标题

# 等待
bb-browser wait @e1                 # 等待元素出现
bb-browser wait --load networkidle  # 等待网络空闲
bb-browser wait --url "**/page"     # 等待 URL 匹配

# 截图
bb-browser screenshot               # 截图
bb-browser screenshot --full        # 全页截图
bb-browser screenshot --annotate    # 带标注截图

# 数据提取
bb-browser get text body > page.txt # 获取全页文本
bb-browser snapshot -i --json       # JSON 格式输出
```

### 登录状态管理

bb-browser 支持 session 持久化，登录一次后复用状态：

```bash
# 首次登录后保存状态
bb-browser state save auth-xiaohongshu.json

# 后续直接加载
bb-browser state load auth-xiaohongshu.json
bb-browser open https://www.xiaohongshu.com/explore

# 使用命名 session 自动持久化
bb-browser --session-name xiaohongshu open https://www.xiaohongshu.com
```

### Ref 生命周期

`@e1`、`@e2` 等引用在页面变化后失效。以下操作后必须重新 snapshot：
- 点击导航链接或按钮
- 表单提交
- 动态内容加载（下拉菜单、弹窗）

### 更多用法

bb-browser 的完整命令参考、认证流程、session 管理等高级用法，参见 `references/tool-reference.md`。

## 信息核实原则

确保获取到的信息是真实可靠的：

- **一手来源优先**：政策→官网原文、企业信息→官方公告页、学术→论文原文、产品→官方文档
- **搜索引擎是定位工具，不是证明工具**：搜索结果只是线索，关键信息要追溯到原始出处
- **多次搜索无质的改进时升级**：不要在搜索引擎上反复换词，而是定位一手来源直接抓取
- **中文互联网内容农场多**：同一段话被复制到几十个站点不代表"多源验证"，要追溯到原始出处
- **标注不确定性**：无法证实的信息标注来源和可信度，不编造或逻辑补全

## References 索引

| 文件 | 何时加载 |
|------|---------|
| `references/bootstrap.md` | 首次初始化环境时；`scripts/bootstrap.sh` 报依赖或配置缺失时；需要安装或配置 `tvly`、XCrawl、`bb-browser` 时 |
| `references/tool-reference.md` | 需要具体命令、参数、示例时；需要使用底层 CLI / HTTP API 时；即使没有安装对应 skill，也要继续完成任务时 |
| `references/decision-tree.md` | 不确定该选搜索、静态抓取还是浏览器自动化时；复杂任务需要更细的路由案例参考时 |
