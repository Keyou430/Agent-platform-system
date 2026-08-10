# 前端开发与移交指南

版本：2026-08-10
适用仓库：`OneAsmallFish/agent-platform-system`
前端目录：`web-platform/`

本文是前端成员开始开发前的操作手册。请先阅读“当前基线”和“开始前置条件”，从已推送且可复现的提交创建短期分支。

## 1. 当前基线

### 1.1 分支

当前远端只保留两个分支：

| 分支 | SHA | 用途 | 状态 |
| --- | --- | --- | --- |
| `main` | `c5f5def` | 默认开发、合并和发布基线 | 已启用保护 |
| `codex/hermes-platform-integration` | `44ebcb7` | Phase B/C 集成及前端移交基线 | PR #1，Draft，等待 review |

旧的 `test` 分支以及已合并的旧 `codex/*` 分支已删除。测试环境以后应使用 GitHub Environment 和部署记录，不重新创建长期 `test` 分支。

PR #1：<https://github.com/OneAsmallFish/agent-platform-system/pull/1>

PR #1 当前不能合并，原因是：

- 仍是 Draft；
- `main` 要求至少 1 个批准；
- 要求最新 push 由其他 reviewer 批准；
- 必须通过 `frontend / quality`；
- 所有 review conversation 必须解决。

### 1.3 当前审阅阻塞项

以下问题已在 PR #1 的本地审阅中复现或由代码路径确认，前端成员不应自行绕过：

| 优先级 | 位置 | 问题与验收要求 |
| --- | --- | --- |
| P1 | `backend/app/routers/auth.py:165-185` | refresh token 先读后撤销，没有行锁或原子条件更新；并发 refresh 可能重复签发 token pair。需增加并发回归测试。 |
| P1 | `backend/migrations/versions/20260729_0005_platform_rag.py:17,71,95-106` | 默认 SQLite 开发配置执行 `alembic upgrade head` 时在 `CREATE EXTENSION vector` 失败，且 migration 使用 PostgreSQL Vector/索引。需明确 SQLite 支持策略并通过迁移回归。 |
| P1 | `deploy/compose.yaml:87-101`、`backend/app/workers/rag_ingestion.py:20-23` | 默认启动 rag-worker，但 `RAG_EMBEDDING_API_KEY` 可为空，worker 会启动失败/反复重启。需改为显式必填或真正可选，并在 `up` 脚本中验证。 |
| P1 | `backend/app/routers/invitations.py:224-237`、`backend/app/services/invitations.py:238-266` | 撤销访客 membership 未撤销旧 `KnowledgeAccessGrant`；再次邀请时旧 grant 仍可能恢复。需撤销/重建 grant 并覆盖“减权后重新邀请”测试。 |
| P1 | `deploy/.env.example:22`、`deploy/scripts/up.ps1:88-91`、`deploy/scripts/up.sh:49-54` | `RAG_QUERY_AUDIT_HMAC_KEY` 的已知占位值未被启动脚本拒绝。需强制随机 secret 或生成后再启动。 |
| P2 | `.github/workflows/frontend-quality.yml` | 当前 PR 只有前端 quality；后端 pytest、Ruff、迁移 smoke 未纳入 required check。合并前需补齐后端/迁移 gate，或附独立部署 gate 证据。 |

平台页调用未实现 endpoint、logout/旧 chat/旧 reminder API 等已在 `de12b5f` 中移除或保持本地 mock，不应重新恢复未经 OpenAPI 确认的请求。

### 1.2 工作区边界

维护者已将此前 135 个 dirty status items 按职责分组并推送：

- `de12b5f`：前端页面、service、类型、mock 和测试；
- `34f3146`：后端 API、模型、权限、附件/链接解析和测试；
- `af67cfd`：Compose、Hermes 钉钉插件/Skill、脚本和交付文档；
- `44ebcb7`：忽略本地 `.omo/`、`.superpowers/` 生成物。

当前维护者工作区 `git status --short` 为 0 项，生成目录保留在本机但不进入 Git。成员不得在共享工作区直接开发；应从最新远端 `main`（或维护者明确指定的集成 commit）创建短期分支：

```bash
git fetch origin --prune
git switch main
git pull --ff-only origin main
git switch -c codex/frontend/<short-topic>
```

## 2. 前端职责边界

### 2.1 可以直接修改

- `web-platform/**`
- 前端构建相关的 `deploy/frontend.Dockerfile`
- 经维护者 review 后的 `deploy/nginx/**`
- 前端 API service、TypeScript 类型和 contract tests
- 与页面验收相关的 Playwright spec

### 2.2 必须先写契约并请求后端 review

- 新增或变更 FastAPI 路由；
- 修改 `backend/app/schemas/**`；
- 修改组织、membership、guest、分享、上传下载权限；
- 修改聊天 SSE、run stop/approval、知识检索；
- 修改数据库模型、迁移或部署配置。

跨边界需求的顺序：

1. 前端 PR 或 issue 先写清 request、response、错误状态和权限要求。
2. 后端维护者在独立提交/PR 中实现 API，并重新导出 OpenAPI。
3. 前端更新 service、类型、contract test 和页面。
4. 两个 PR 必须在同一个可验证基线中联调。

### 2.3 禁止事项

- 不直接 push `main`；
- 不修改 `main`/环境部署指针；
- 不提交 `.env`、token、密码、真实用户数据或 Playwright auth state；
- 不从 `User.default_organization_id` 推导当前组织权限；
- 不在浏览器日志、错误提示或截图中暴露邀请 token、refresh token 或 provider secret；
- 不把 mock 数据当成真实后端能力对外承诺；
- 不在前端 PR 中顺便提交数据库迁移或生产部署变更。

## 3. API 文档和契约

### 3.1 权威顺序

API 文档必须按以下顺序判断：

1. 运行实例的 `/openapi.json` 和 `/docs`；
2. `backend/app/routers/*.py` 与 `backend/app/schemas/*.py`；
3. [OpenAPI 快照](../backend/docs/openapi.json)；
4. [API 集成指南](../backend/docs/api-integration-guide.md)；
5. `web-platform/src/api/services/*.ts`、`web-platform/src/shared/types/*.ts` 和 contract tests。

快照由后端生成，禁止手工编辑 schema。后端变更后执行：

```powershell
cd backend
.\.venv\Scripts\python.exe scripts/export_openapi.py
git diff --exit-code -- docs/openapi.json
```

第二条命令用于确认快照已同步。若 API 有变化，应把导出的快照与后端代码放在同一提交中。

### 3.2 前端常用 API

| 功能 | 前端入口 | API 约束 |
| --- | --- | --- |
| 登录/刷新 | `src/api/services/auth.ts` | `/auth/login`、`/auth/refresh`、`/auth/me`；refresh token 单次旋转 |
| 组织切换 | `auth.ts` | `/auth/organizations`、`/auth/switch-organization`；切换后使用新 token |
| Chat session | `src/api/services/chat.ts` | 创建、列表、历史、删除均按 session；消息使用 SSE |
| Chat SSE | `src/api/services/chatStream.ts` | `POST /chat/sessions/{id}/messages`，使用 `fetch` + `ReadableStream` |
| 知识库 | `src/api/services/knowledge.ts` | list/create/upload/ingest/preview/download/grant/archive/restore/purge |
| 门户 | `src/api/services/enterprise.ts` | 公告、已读、todo 均受当前组织约束 |
| Dashboard | `src/api/services/dashboard.ts` | layout 使用 revision；409 时保留用户草稿 |
| Work items | `src/api/services/workItems.ts` | 服务端状态机权威，状态事件可追溯 |
| Reminders | `src/api/services/reminders.ts` | list/create/update/delete/complete；当前没有调度器和外部通知 |
| Skills/Memory | 对应 service | 当前部分能力仍是兼容 mock，不要承诺持久化或真实 provider 行为 |

### 3.3 Chat SSE 必须遵守

消息不能调用旧的 `/chat/messages`。正确路径是：

```text
POST /api/chat/sessions/{session_id}/messages
Accept: text/event-stream
```

前端至少处理：

- `run.created`
- `response.output_text.delta`
- tool/approval 事件
- `knowledge.context`
- `response.completed`
- `response.failed`
- `response.cancelled`
- `upstream.disconnected`

非终态断流不能显示成“已完成”。401 只能通过统一 refresh 流程重试一次；不能在每个组件内自行刷新 token。

### 3.4 当前必须避免的旧路径

以下路径不属于当前后端契约：

- `/chat/messages`
- `/auth/logout`
- `/knowledge/ai-query`
- `/platform/{platform}`
- `/reminders/{id}` detail
- `/reminders/{id}/trigger`
- `/reminders/{id}/cancel`

当前工作区已经移除这些入口，平台页在后端 OAuth/activity API 正式批准前只使用本地 presentation 数据。新页面不能重新引入这些调用。

### 3.5 组织和错误约束

- 受保护请求使用 `Authorization: Bearer <access_token>`；
- 当前组织来自 token-bound organization context 和 membership role；
- 401：重新认证或走统一 refresh；
- 403：权限不足，不要通过前端隐藏绕过；
- 404：资源不存在或跨组织资源被隐藏；
- 409：revision/状态冲突，应保留用户草稿并提示重试；
- 422：输入或业务校验错误；
- 普通错误最终统一为 `{"error":{"code":"...","message":"..."}}`，前端暂时兼容 FastAPI `detail`。

当前工作树 FastAPI 为 87 paths / 115 operations，而已提交快照为 83 paths / 109 operations。新增附件、link preview、fixed contexts、work item update/delete 等能力必须先完成后端提交和 OpenAPI 刷新，才能作为正式交接 API。

## 4. 本地开发

### 4.1 前端依赖

CI 使用 Node 22。建议本地使用相同主版本：

```powershell
cd web-platform
npm ci
```

不要提交本地 `.env`。如需配置 API 地址，使用本地未跟踪文件或 shell 环境变量。

### 4.2 Mock 模式

Mock 模式用于组件、service 和大部分单元测试：

```powershell
$env:VITE_USE_MOCK='true'
npm run test:ci
```

Mock 模式不应访问非认证真实 API。若测试意外触发 Axios 请求，先检查 service 是否错误地绕过了 `selectServiceImplementation`。

### 4.3 本地页面

```powershell
npm run dev -- --host 127.0.0.1
```

默认地址：<http://127.0.0.1:5173/>
常用入口：`/login`、`/portal`、`/workspace`、`/knowledge`、`/calendar`、`/platform/feishu`、`/platform/dingtalk`。

### 4.4 Real-mode build

生产构建必须明确关闭 mock：

```powershell
$env:VITE_USE_MOCK='false'
npm run build
```

构建通过只表示 TypeScript、Vite 和模块依赖正确，不代表真实后端所有流程已经联调。真实登录、SSE、上传下载和组织隔离仍需后端环境验证。
## 5. 分支和提交流程

只有在 PR #1 合并、OpenAPI 快照同步、工作区完成分组后，才执行以下流程：

```powershell
git fetch origin --prune
git switch main
git pull --ff-only origin main
git switch -c frontend/<issue>-<slug>
```

分支命名示例：

```text
frontend/42-knowledge-filter
frontend/57-calendar-mobile-layout
frontend/63-chat-attachment-preview
```

提交信息建议：

```text
feat(web): add knowledge filter
fix(web): preserve calendar draft on conflict
test(web): cover mobile drawer navigation
docs(web): document chat attachment contract
```

每次提交前只检查声明范围：

```powershell
git status --short
git diff -- web-platform
git add web-platform/src/pages/KnowledgePage.tsx
git add web-platform/src/pages/KnowledgePage.test.tsx
git diff --cached --check
git commit -m "feat(web): add knowledge filter"
git push -u origin frontend/<issue>-<slug>
```

不要使用 `git add -A`。如果一个功能同时需要后端改动，先拆成 API PR 和前端 PR，或让维护者明确批准同一个集成 PR 的文件范围。

## 6. Pull Request 要求

PR base 固定为 `main`。请使用仓库中的 [PR 模板](../.github/pull_request_template.md)，并填写：

- 目标和验收标准；
- 页面、路由和组件范围；
- API request/response/error 契约；
- 当前组织、membership、guest 和数据可见性边界；
- 未修改的范围；
- lint/test/build 的完整命令和文件/测试数量；
- 桌面与 390px 移动端截图；
- 未覆盖风险；
- 回滚方式。

PR 必须满足：

- `frontend / quality` 通过；
- 至少 1 个 reviewer 批准；
- `web-platform/**` 的 CODEOWNERS review 通过；
- 新 commit 后重新取得最新 push approval；
- 所有 conversation resolved；
- 不包含 secret、真实数据或无关文件。

普通前端 PR 使用 squash merge。PR #1 是历史集成 PR，保留阶段提交，不作为成员日常 PR 范例。

## 7. CI 检查

工作流文件：[`.github/workflows/frontend-ci.yml`](../.github/workflows/frontend-ci.yml)。触发条件是：

- 针对 `main` 的 Pull Request；
- push 到 `main`；
- 前端、前端 Docker/Nginx 或 workflow 文件发生变化。

CI 顺序：

1. `npm ci`
2. `npm audit --omit=dev --audit-level=high`
3. `npm run lint`
4. `VITE_USE_MOCK=true npm run test:ci`
5. `VITE_USE_MOCK=false npm run build`
6. 上传 `dist` artifact，保留 7 天

`test:ci` 使用单线程和单文件执行：

```text
vitest run --maxWorkers=1 --fileParallelism=false
```

这是当前稳定门禁。默认并行 Vitest 在本机曾出现动态导入 5 秒超时，因此不要把普通 `npm test` 的偶发结果当成 CI 失败根因。

## 8. CD 和部署边界

当前仓库没有自动 SSH 部署流程。维护者仍通过授权主机上的 `deploy/scripts/up.*` 完成部署，并验证容器 ID、健康状态和回滚。

推荐的后续 CD 分层：

1. PR：只运行 CI，不连接服务器，不使用生产 secret。
2. 合并 `main`：生成带 commit SHA 的前端 artifact/image，经过 `test` Environment 审批后部署测试环境。
3. 生产：仅允许 `workflow_dispatch`、production Environment 审批和指定 commit SHA。

前端部署不能暗示数据库迁移已执行。若同一 release 包含迁移，必须单独记录备份、迁移、验证和回滚 gate。
## 9. 手工验收

### 9.1 每个页面至少验证

- 登录页可以加载，输入框可交互；
- 桌面 viewport 无水平溢出；
- 390px viewport 无水平溢出和遮挡；
- loading、empty、error、success 状态均有界面；
- API 失败不会静默显示成功；
- 浏览器 console 没有本次改动引入的 error/warn；
- 刷新页面后组织、session 或草稿行为符合设计；
- 退出登录后 token/session 清理完成。

### 9.2 真实 API 流程

需要后端环境和测试账号才能宣称通过：

- login -> profile -> organization list；
- organization switch 后重新加载组织范围数据；
- chat session create -> SSE message -> history；
- knowledge list -> upload/ingest -> preview/download；
- work item status transition 和 conflict；
- guest/invitation 失败时不显示 token；
- 跨组织资源返回 403/404，不泄露数据。

## 10. 交接签收清单

### 维护者在交给成员前确认

- [ ] PR #1 已经 review 并合入 `main`；
- [ ] OpenAPI 快照与后端路由一致；
- [ ] 后端/API、deploy、frontend 已形成独立提交；
- [ ] `main` protection 和 required check 仍有效；
- [ ] 当前没有需要成员猜测的 dirty 文件；
- [ ] 已邀请正确的 GitHub username；
- [ ] 已提供测试账号和非生产 API 地址；
- [ ] 已说明 mock 与 real mode 的差异；
- [ ] 已确认没有把 `.env` 或真实数据交给成员。

### 成员开始任务前确认

- [ ] `git switch main` 后能正常 `git pull --ff-only`；
- [ ] Node 主版本与 CI 一致；
- [ ] `npm ci` 完成；
- [ ] `npm run lint` 通过；
- [ ] `VITE_USE_MOCK=true npm run test:ci` 通过；
- [ ] 理解当前页面对应的 API 和组织权限边界；
- [ ] 已在 issue/PR 中写出验收标准和回滚方式。

### PR 合并前确认

- [ ] 只修改声明范围；
- [ ] OpenAPI/service/type/contract test 同步；
- [ ] lint、test、build 和 audit 全部通过；
- [ ] 桌面、390px、loading、empty、error 状态有证据；
- [ ] reviewer approval、latest push approval 和 conversation resolution 完成；
- [ ] 合并后可以从 artifact 或指定 commit 回滚。

## 11. 常用故障处理

### Vitest 并行超时

使用串行门禁，不要提高单个测试 timeout 来掩盖机器资源问题：

```powershell
$env:VITE_USE_MOCK='true'
npm run test:ci
```

### API 返回 401

确认请求经过统一 `client`，token 未写入日志；不要在组件内重复实现 refresh。检查 refresh token 是否仍为单次旋转流程。

### API 返回 403/404

先检查当前 organization context、membership role 和资源 owner，再检查 URL 是否存在于运行实例 `/openapi.json`。不要通过前端隐藏按钮解决权限错误。

### API 返回 409

这是 revision 或状态机冲突。保留用户未提交草稿，重新加载服务端版本后让用户确认，不要静默覆盖。

### build 出现大 chunk warning

当前是非阻塞 warning。功能 PR 不应通过随意提高阈值隐藏它；后续单独做 route-level code splitting。

## 12. 联系和交付方式

前端成员的日常交付是短分支 + 小 PR，不是共享 dirty 工作区。遇到跨边界问题时，在 PR 中附上：

1. 复现步骤；
2. 实际 request/response 或错误状态；
3. 对应 OpenAPI operationId；
4. 当前 organization/membership；
5. 已运行的命令和结果；
6. 是否需要后端、部署或权限变更。

维护者确认以上信息后，再决定是前端修复、后端 API PR，还是部署流程变更。
