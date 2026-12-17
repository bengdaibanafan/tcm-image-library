# 中药影像库 · TCM Image Library

一个用于集中存储、管理和检索中药饮片及药材影像资料的 Web 应用。免登录即可浏览检索，登录后可上传录入，访客可投稿并由管理员审核入库，支持 AI 拍照识别。

> 本项目为单文件前端原型 + WorkBuddy 云服务（PostgreSQL / 对象存储 / 登录 / 免密钥大模型）的组合实现，无需自建服务器。

## 功能特性

- **影像录入与元数据**：上传图片并录入药材名称、别名、拉丁学名、科属、性味归经、功效主治、产地、采集时间、炮制方法、标签等；图片压缩后直传对象存储。
- **检索与筛选**：关键词（名称/别名/拼音/拉丁名/功效/主治）+ 科属、性、味、归经、标签、分类、产地、采集时间区间的组合筛选；网格/列表切换与三种排序。
- **分类与标签**：树形分类（植物药→根茎/果实种子/花/皮/全草，以及菌类、动物类、矿物类）与自定义标签，仅管理员可维护。
- **免登录浏览**：`anon` 角色只读访问，打开即用，适合对外展示与检索。
- **访客投稿 + 审核**：未登录用户可提交药材资料（最多 3 图），进入 `submissions` 待审表；管理员「通过并入库」时图片转存云存储并写入正式库。
- **AI 拍照识别**：调用内置多模态大模型返回最多 3 个候选（正名/置信度/依据），并自动匹配库内条目；访客有每小时 10 次免费额度。
- **演讲辅助**：详情大图灯箱（←→/Esc）、页面内形状级超链接按钮、演讲者备注。
- **响应式**：桌面多栏、≤960px 侧边栏抽屉、≤560px 双列卡片。

## 技术栈

| 层 | 方案 |
|---|---|
| 前端 | 原生 HTML / CSS / JavaScript（单文件 `index.html`），hash 路由 |
| 云服务 | WorkBuddy Cloud SDK（`@tencent-ai/workbuddy-cloud-sdk`） |
| 数据库 | PostgreSQL（JSONB 存性味归经/标签/影像数组），RLS 行级安全 |
| 存储 | 对象存储 + 签名 URL |
| 登录 | 邮箱验证码 / 微信扫码 OAuth |
| AI | `cloud.llm` 免密钥多模态模型 |

## 快速开始

1. 在 WorkBuddy 中开通云服务，创建一个 Web 应用（拿到 `endpoint` 与 `publishableKey`）。
2. 在云服务的数据库控制台执行 [`database/schema.sql`](database/schema.sql)。
3. 复制配置模板并填写：

   ```bash
   cp config.example.js config.js
   # 编辑 config.js，填入 endpoint 与 publishableKey
   ```

4. 用浏览器打开 `index.html`（或部署到任意静态托管）。

`config.js` 已在 `.gitignore` 中，不会被提交。**不要把真实 publishableKey 提交到公开仓库。**

若未配置，页面会显示配置引导而不是白屏。

## 数据表结构

| 表 | 用途 | 关键字段 |
|---|---|---|
| `materials` | 药材主表（一对多影像） | `owner_id`、`name`、`family/genus`、`nature`、`flavor[]`、`meridian[]`、`efficacy`、`indications`、`origin`、`collection_time`、`tag_ids[]`、`images[]` |
| `images` | 以 JSONB 数组嵌入 `materials.images` | `path` / `src`、`type`、`caption` |
| `categories` | 树形分类（`parent_id` 自关联） | `name`、`parent_id` |
| `tags` | 标签字典 | `name`、`color` |
| `admins` | 管理员名单 | `user_id` |
| `submissions` | 访客投稿与审核 | `status`、`reviewer_note`、`reviewed_by`、`reviewed_at` |

关系：`materials.category_id → categories.id`；`materials.tag_ids[] → tags.id`；一个药材可含多张影像。

## 权限模型（RLS）

| 身份 | 读 | 写 |
|---|---|---|
| 访客 anon | 药材/分类/标签只读 | 仅可插入 `status='pending'` 的投稿 |
| 登录用户 | 全部只读 | 仅可增删改自己的药材 |
| 管理员 | 全部只读 + 投稿审核 | 分类/标签维护、投稿审核入库 |

首位登录用户通过 `claim_first_admin()` 自动成为管理员，之后在「系统设置」中按用户 ID 增删管理员。

## 目录结构

```
.
├── index.html              # 应用主体（HTML/CSS/JS 单文件）
├── config.example.js       # 云服务配置模板
├── database/
│   └── schema.sql          # 完整建表 + RLS + 初始数据脚本
├── .gitignore
└── README.md
```

## 图片来源与许可

示例药材影像来自 Wikimedia Commons（公有领域 / CC 系列），以直链方式引用，每条记录均标注来源、许可与作者。示例数据未随开源仓库分发，请自行导入或录入。

## 免责声明

AI 识别结果仅供参考，不能替代专业鉴定；用药请遵医嘱。

## License

[MIT](LICENSE) © 2026 Yao Zhiming
