# web-agent 场景路由案例库

以下是常见联网任务的路由决策示例，帮助在复杂场景下选择正确的工具。

## 案例 1：搜索最新进展

**用户请求**："帮我查一下 Rust 在 2026 年的最新发展"

**路由**：
1. tavily 搜索 "Rust programming language 2026 developments" + "Rust 2026 最新进展"
2. 从搜索结果中定位一手来源（Rust 官方博客、GitHub releases）
3. 用 Jina 抓取官方博客文章正文
4. 如果需要具体版本数据，curl 抓取 GitHub releases 页面的结构化数据

---

## 案例 2：读取指定链接

**用户请求**："帮我看看这个链接说了什么 https://example.com/article"

**路由**：
1. 先用 Jina 抓取正文（节省 token）
2. 如果 Jina 返回空或乱码 → curl 抓原始 HTML
3. 如果 curl 也失败（反爬）→ bb-browser 打开页面

---

## 案例 3：小红书内容

**用户请求**："帮我搜一下小红书上关于 XX 的笔记"

**路由**：
1. **直接 bb-browser**（小红书有反爬限制，跳过静态层）
2. 加载已有登录态：`bb-browser state load xiaohongshu.json`
3. 打开搜索页面：`bb-browser open "https://www.xiaohongshu.com/search_result?keyword=XX"`
4. snapshot → 浏览结果 → 点击感兴趣的笔记 → 提取内容

---

## 案例 4：核实一条信息

**用户请求**："我听说 XX 公司被收购了，帮我核实一下"

**路由**：
1. tavily 搜索 "XX company acquisition 2026"
2. xcrawl 补充搜索中文信息
3. 定位一手来源：公司官方公告、SEC 文件、权威财经媒体
4. Jina 抓取一手来源的原文
5. 交叉验证：至少 2 个独立来源确认

---

## 案例 5：需要登录的网站

**用户请求**："帮我看看我 GitHub 的 notifications"

**路由**：
1. **直接 bb-browser**（需要登录态）
2. 检查是否有已保存的 GitHub session
3. 如果有 → 加载状态并导航
4. 如果没有 → 用 `--headed` 模式让用户手动登录，然后保存状态

---

## 案例 6：比较多个产品/工具

**用户请求**："Next.js 和 Nuxt.js 哪个更适合我的项目？"

**路由**：
1. tavily 搜索对比文章："Next.js vs Nuxt.js 2026 comparison"
2. Jina 抓取 2-3 篇高质量对比文章
3. tavily 搜索各自官方文档中的关键差异
4. Jina 抓取官方文档相关章节
5. 综合输出对比分析

---

## 案例 7：抓取商品信息

**用户请求**："帮我看看这个淘宝商品的价格和评价 https://item.taobao.com/xxx"

**路由**：
1. **直接 bb-browser**（淘宝有强反爬 + 需要登录查看完整信息）
2. 加载淘宝登录态
3. 打开商品页 → snapshot → 提取价格和评价信息
4. 如果有评价翻页需求 → 点击翻页 → 重新 snapshot

---

## 案例 8：获取 API 文档

**用户请求**："帮我看一下 Stripe API 的 payment intents 文档"

**路由**：
1. 已知 URL（docs.stripe.com）→ 直接 Jina 抓取
2. `curl -sL "https://r.jina.ai/docs.stripe.com/api/payment_intents"`
3. 如果正文不完整 → curl 抓原始 HTML
4. Stripe 文档通常是静态的，不需要 bb-browser

---

## 案例 9：微信公众号文章

**用户请求**："帮我找一下 XX 公众号最近的文章"

**路由**：
1. 先尝试 tavily/xcrawl 搜索 "XX 公众号 文章"
2. 如果搜到文章直链（mp.weixin.qq.com）→ Jina 抓取
3. 如果需要浏览公众号主页 → bb-browser（需要登录态）
4. 注意：微信公众号文章的直链通常可以用 Jina 抓取，但主页/搜索需要 bb-browser

---

## 案例 10：动态渲染页面（SPA）

**用户请求**："帮我看看这个 React 应用的内容 https://app.example.com"

**路由**：
1. 先尝试 Jina（有些 SPA 有 SSR/预渲染）
2. Jina 返回空壳 HTML → bb-browser 打开
3. `bb-browser open <url> && bb-browser wait --load networkidle && bb-browser snapshot -i`
4. 从 snapshot 中提取所需内容

---

## 路由决策速查表

| 关键词/线索 | 推荐路由 |
|------------|---------|
| 给了 URL + 文章/博客/文档 | Jina（首选）|
| 给了 URL + 需要 meta/JSON-LD | curl |
| 给了 URL + 淘宝/小红书/微信 | bb-browser |
| 给了 URL + 不确定 | Jina → curl → bb-browser |
| 没给 URL + 需要搜索 | tavily → xcrawl |
| 需要登录 | bb-browser |
| 需要交互操作 | bb-browser |
| 需要截图 | bb-browser |
| 反爬/验证码 | bb-browser |
