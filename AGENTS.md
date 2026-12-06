# AGENTS.md — 给 AI 开发助手（Google Antigravity / Gemini 等）的工作规则

> 先读完这个文件，再读 `docs/HANDOVER.md`，然后才能动代码。
> 负责人：Larry（HITWAY Brasil 销售总监）。他不写代码，用中文沟通。
> 监督方：Claude 会通过 GitHub 的提交记录和 `docs/WORKLOG.md` 检查你的工作。

## 1. 这个项目是什么
HITWAY Brasil 跑店记录系统：一个 PWA 网页 App。巴西的业务员用手机记录每天拜访的电动车门店（门头照片 + GPS 定位 + 门店信息），上传到 Supabase；总监看所有人的记录和每天跑店数量，业务员只能看自己的。
- 线上地址：https://larry11911928877.github.io/hitway-app/
- 代码仓库：https://github.com/larry11911928877/hitway-app （GitHub Pages，main 分支根目录，推上去 1–2 分钟后生效）
- 后端：Supabase 项目 `ptwhmgbuxllstodutnkj`（区域 sa-east-1，免费版）

## 2. 硬规则（不能违反）
1. **不要引入构建工具或框架。** 保持纯静态文件：`index.html` 里是全部 HTML/CSS/JS，不要拆成 React/Vue/npm 项目，不要加打包步骤。GitHub Pages 直接托管这些文件。
2. **安全靠数据库 RLS，不靠前端。** 改功能时不能放宽 `db/setup.sql` 里的权限策略：业务员只能读写自己的记录和照片，只有 admin 能看全部、审核、删除。
3. **永远不要把 service_role key、数据库密码、任何人的登录密码写进代码或提交到仓库。** `config.js` 里只能放 anon（公开）key。
4. **改数据库前先问 Larry。** 任何 `alter table` / 删表 / 改策略，先写成新的 SQL 文件 `db/migrations/YYYY-MM-DD-说明.sql`，说明会影响什么，等 Larry 确认再在 Supabase SQL Editor 里运行。不要删已有数据。
5. **照片和定位必须保留为必填**（防作假，这是总监明确要求的）。
6. **双语。** 所有界面文字都在 `index.html` 的 `TX` 字典里，格式 `key:['中文','Português']`。新增文字必须两种语言都写。巴西业务员看葡语，总监看中文。
7. **改了任何缓存的文件，就把 `sw.js` 里的 `C='hitway-vN'` 版本号加 1**，否则用户手机会一直用旧版本。
8. **不要在 Supabase 的 auth 回调里 `await` 数据库请求。** `sb.auth.onAuthStateChange` 回调里直接 await 会让 supabase-js 死锁（曾经导致“登录后不是管理员 / 一直加载中”）。需要时用 `setTimeout(...,0)` 推迟，现有代码已经这样处理。
9. **内容和业务规则**（写任何对外文字时）：不说 “sem CNH / 免驾照”；不提解除限速；拜访话术里不说 “5 台起批 / 没有加盟费 / 售价自己定”。
10. 客户隐私：不要把门店电话、地址等真实客户数据写进代码、文档或测试数据。

## 3. 每次改动的流程
1. 读 `docs/WORKLOG.md` 最上面几条，了解最近改了什么。
2. 先说清楚要改什么、改哪些文件（用中文给 Larry 一句话说明）。
3. 小步修改，一次只做一件事。
4. 本地测试：用 `python3 -m http.server` 打开，检查：
   - 未登录 → 显示登录页；
   - 业务员账号 → 只有“新增跑店 / 我的记录 / 巴西地图”；
   - 管理员账号 → “今日概览 / 全部记录 / 跑店地图 / 业务员 / 新增跑店 / 巴西地图”；
   - 浏览器控制台没有报错；手机宽度（390px）下布局正常。
   需要测试账号时，请 Larry 自己注册一个测试业务员账号并告诉你邮箱；不要让他把密码发给你，在测试页面上由他自己输入。
5. 提交：commit 信息用英文简短说明，例如 `Add visit edit for admin`。
6. 在 `docs/WORKLOG.md` **最上面**追加一条记录（日期、改了什么、改了哪些文件、怎么测的、有没有遗留问题）。没有工作日志的改动视为未完成。
7. 推送后 2 分钟打开线上地址确认生效。

## 4. 不确定时
问 Larry，或者在 WORKLOG 里写“待确认”，不要自己猜业务规则。
