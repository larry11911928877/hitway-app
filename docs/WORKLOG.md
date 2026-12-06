# 工作日志（最新的写在最上面）

每次改动都要加一条：日期 · 谁改的 · 改了什么 · 改了哪些文件 · 怎么测试的 · 遗留问题。

---

## 2026-12-06 · Claude · 交接给 Antigravity
- 新增 `AGENTS.md`（AI 工作规则）、`docs/HANDOVER.md`（系统说明）、`docs/WORKLOG.md`、`db/setup.sql`（数据库脚本备份）。
- 没有改动 App 代码。

## 2026-12-02 · Claude · 修复登录卡住、加快加载
- `index.html`：auth 回调里不再 await 数据库（修复登录后显示不是管理员、从地图返回一直加载）；读取资料失败会重试 3 次并提示；管理员打开默认进“今日概览”；Leaflet 改为延迟加载。
- `sw.js`：版本 hitway-v2；本站文件 3 秒超时退回缓存，CDN 先用缓存。
- 测试：管理员账号登录 → 概览正常；巴西地图 → ← App 立即返回。

## 2026-12-02 · Claude · 首次上线
- 建立 Supabase 项目和数据库（db/setup.sql）、GitHub Pages 仓库，上线 index.html / map.html / config.js / sw.js / manifest / icon.svg。
- 设置 larry11911928877@gmail.com 为管理员。
