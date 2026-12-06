# HITWAY 跑店 App —— 系统交接文档

最后更新：2026-12-06 · 作者：Claude（原开发） · 接手：Google Antigravity · 负责人：Larry

---

## 1. 业务背景
- HITWAY 是电动车品牌（电动滑板车、电动自行车、电摩、越野车），在巴西做 B2B：招**批发商 / 门店**合作（revenda / atacado），不做区域独家代理。
- 业务员（巴西本地人，看葡语）在各城市跑电动车店、摩托车店，记录拜访情况。
- Larry 是销售总监（看中文），要求：
  1. 业务员填的数据**自动上传服务器**；
  2. **总监看全部，业务员互相看不到**；
  3. 总监每天能看到**每个人跑了多少家店**；
  4. **照片 + 定位必须有**，防止作假。

## 2. 架构一览
```
手机浏览器（PWA，添加到主屏幕）
   │  index.html（全部界面和逻辑） + config.js（Supabase 地址和 anon key）
   │  sw.js（离线缓存） + manifest.webmanifest + icon.svg
   │  map.html（巴西 27 州地图，独立的学习工具页）
   ▼
GitHub Pages：https://larry11911928877.github.io/hitway-app/
   ▼  supabase-js 2.45.4（CDN）
Supabase（ptwhmgbuxllstodutnkj，sa-east-1）
   ├─ Auth：邮箱 + 密码（已关闭邮箱验证）
   ├─ Postgres：profiles、visits（RLS 权限）
   └─ Storage：私有桶 storefront（门头照片）
```
CDN 依赖：supabase-js（jsdelivr）、Leaflet 1.9.4（unpkg，延迟加载）、OpenStreetMap 瓦片；map.html 用 `@svg-country-maps/brazil@1.0.3`（jsdelivr）和 Google Fonts。

## 3. 文件说明
| 文件 | 作用 |
|---|---|
| `index.html` | 主 App，单文件：CSS + HTML + JS。双语字典 `TX`，下拉选项 `o_type/o_sales/o_int/o_next`。 |
| `config.js` | `window.HW_CONFIG = { url, key }`，key 是 **anon 公开 key**（可以公开，安全靠 RLS）。 |
| `sw.js` | Service Worker。本站文件：先网络、3 秒超时退回缓存；CDN：先缓存、后台更新。版本号 `C='hitway-v2'`。 |
| `manifest.webmanifest` | PWA 名称“HITWAY 跑店”、图标、standalone。 |
| `icon.svg` | 绿底黄圈 “HW” 图标。 |
| `map.html` | 巴西地图学习页：27 州中文名 + 缩写 + 区号（DDD），主要城市、练习题、错题本、“我的客户”（只存手机本地 localStorage）。顶部有 “← App” 返回主 App。 |
| `db/setup.sql` | 数据库完整建表 + 权限 + 触发器（已经在 Supabase 运行过）。 |
| `AGENTS.md` | AI 助手工作规则。 |
| `docs/WORKLOG.md` | 每次改动的工作日志（必须维护）。 |

## 4. 数据库（详见 `db/setup.sql`）
**profiles**：`id`(=auth.users.id) · `name` · `email` · `phone` · `role`('rep'|'admin') · `approved`(bool，默认 false) · `created_at`
- 注册时触发器 `handle_new_user` 从注册信息自动建一行。
- 新业务员 `approved=false`，必须总监在 App“业务员”页点“通过”。

**visits**：`id` · `rep_id`(默认 auth.uid()) · `created_at` · `store_name`(必填) · `city` · `state` · `store_type` · `contact_name` · `whatsapp` · `monthly_sales` · `brands` · `interest` · `next_step` · `notes` · `lat`/`lng`(必填) · `accuracy` · `photo_path`(必填)

**权限（RLS）**
- 函数 `is_admin()`、`is_approved()`（security definer）。
- profiles：本人或 admin 可读；只有 admin 可改（审核 / 停用）。
- visits：已审核的本人可新增；本人或 admin 可读；只有 admin 可删除。
- storage `storefront`：已审核的本人只能上传到 `{自己的uid}/...`；本人或 admin 可读。前端用签名链接（signed URL）显示照片。

**管理员**：目前只有 `larry11911928877@gmail.com` 是 admin。新增管理员要在 Supabase SQL Editor 运行：
```sql
update public.profiles set role='admin', approved=true
where id=(select id from auth.users where email='邮箱');
```

## 5. App 功能
**业务员**：新增跑店（拍门头照 → 自动压缩到 1280px JPEG → 必须拿到 GPS → 填表 → 上传）、我的记录（最近 30 天）、巴西地图。
- 没网时记录存进 localStorage 队列 `hw-queue`，有网后自动补传。

**总监（admin）**：
- 今日概览：今天跑店数、今天在跑的人数、近 7 天每人每天的家数、最后提交时间。
- 全部记录：按日期 / 业务员筛选，看照片，点定位打开 Google 地图，导出 CSV，删除记录。
- 跑店地图：Leaflet 地图上显示所有记录点（每个业务员一种颜色）。
- 业务员：审核通过 / 停用。

**下拉选项（中 / 葡）**
- 门店类型：电摩/电动车店、摩托车店、自行车店、综合车行、其他
- 月销电动车：不卖、1–10、10–30、30–50、50+
- 意向：高、中、低、没兴趣
- 下一步：发价目表、约再次拜访、等对方回复、准备下单、已下单、不合作

## 6. 部署和修改
- 改代码 → 推到 `main` → GitHub Pages 自动发布（1–2 分钟）。
- 改了被缓存的文件要给 `sw.js` 的版本号加 1。
- 用户端更新：把 App 完全关掉再打开（必要时两次）。
- 注意：GitHub 网页“Upload files”在这个账号上曾经失败（上传任务 404），之前都用网页编辑器逐个提交。Antigravity 用本地 git 推送就没有这个问题。

## 7. 账号和权限（不要把密码写进任何文件）
| 服务 | 账号 | 说明 |
|---|---|---|
| GitHub | larry11911928877 | 仓库 hitway-app（公开） |
| Supabase | 组织 “HITWAY Brasil” | 项目 hitway-app（ptwhmgbuxllstodutnkj） |
| App 管理员 | larry11911928877@gmail.com | 总监账号 |
登录都由 Larry 本人操作。

## 8. 已知问题 / 注意
1. 免费版 Supabase **7 天没有任何请求会自动暂停**，需要到后台点恢复。业务员每天在用就不会暂停。
2. 免费版存储 1 GB；照片约 150–300 KB/张，约 4000–6000 张后需要清理或升级。
3. OpenStreetMap 瓦片只适合小流量。
4. `map.html` 的“我的客户”只存在手机本地，不会上传，和主 App 的数据无关。
5. 仓库根目录的 `icon-192.png` / `icon-512.png`、`setup.sql`（旧副本，以 `db/setup.sql` 为准）、`test.txt`（测试文件）目前没用到；manifest 只用 `icon.svg`。iOS 主屏图标在部分版本上可能显示为页面截图，可以把 PNG 图标加进 manifest 和 apple-touch-icon 改善。
6. 时间按手机本地时区（巴西 UTC−3）计算“今天”。

## 9. 待办想法（未开始，做之前问 Larry）
- 总监给记录写跟进备注 / 改状态（例如从“发价目表”到“已下单”）。
- 同一门店多次拜访合并成“客户档案”。
- 每日 / 每周跑店数据报表（按城市、按业务员）。
- 业务员上下班打卡、每日目标家数。
- PNG 图标、更好的 iOS 安装体验。
