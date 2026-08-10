# AI 分析台 — 后端 API 接口文档

本文档描述 AI 分析台前端所需的所有后端 API 接口，包括已有可复用接口与新增需求。

---

## 1. 已有接口（前端已对接，无需修改）

### 1.1 获取知识库映射列表
```
GET /api/v1/knowledge/mappings
```
**说明**：返回所有知识库映射（FastGPT 数据集绑定）。

**使用场景**：左侧「全部资料/文件」标签页的数据源。

**响应格式**：
```json
{
  "items": [
    {
      "id": "uuid",
      "display_name": "产品手册",
      "resource_type": "dataset",
      "resource_id": "kb-prod-001",
      "fastgpt_dataset_id": "ds_abc123",
      "fastgpt_app_id": "app_xyz",
      "enabled": true,
      "is_default_import_target": false,
      "stale": false
    }
  ]
}
```

**前端说明**：
- `resource_type` 用于左侧标签过滤：`"all"`（全部）、`"link"`（链接）、`"file"`（文件）、`"dataset"`（其他）
- `enabled: false` 的项在管理界面显示为"已停用"

### 1.2 更新知识库映射
```
PATCH /api/v1/knowledge/mappings/{id}
```
**使用场景**：管理界面中的重命名、启用/停用、设为默认。

**请求体**（仅发送需修改的字段）：
```json
{
  "display_name": "新产品手册",
  "enabled": true,
  "is_default_import_target": true
}
```

### 1.3 删除知识库映射
```
DELETE /api/v1/knowledge/mappings/{id}
```

### 1.4 上传文件到知识库
```
POST /api/v1/knowledge/imports
Content-Type: multipart/form-data
```
**使用场景**：用户通过 "+" 按钮上传本地文件或拖拽文件到 AI 分析台。

**请求**：
```
file: (binary)
```

**响应**：
```json
{
  "id": "import_123",
  "import_id": "imp_456",
  "file_name": "report.pdf",
  "dataset_id": "ds_abc123",
  "status": "completed"
}
```

### 1.5 获取聊天会话列表
```
GET /api/v1/chat/sessions
```
**使用场景**：右侧会话面板展示会话列表。

### 1.6 同步聊天消息到后端
```
POST /api/v1/chat/messages
```
**使用场景**：Fire-and-forget 消息同步（不阻塞 UI）。

---

## 2. 已有接口（需要扩展）

### 2.1 AI 对话接口 ⚠️ 需要扩展
```
POST /api/v1/knowledge/chat
```

**当前请求体**：
```json
{
  "question": "用户问题",
  "mode": "auto",
  "session_id": "s_1234567890",
  "command_mode": true
}
```

**扩展后的请求体**（新增字段）：
```json
{
  "question": "请总结这些文档的核心观点",
  "mode": "auto",
  "session_id": "s_1234567890",
  "command_mode": true,
  "context_ids": ["kb-prod-001", "kb-fin-002"]
}
```

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| `question` | string | ✅ | 用户问题 |
| `mode` | string | ✅ | `"auto"`（智能）、`"rag"`（知识库检索）、`"chat"`（纯对话） |
| `session_id` | string | ✅ | 会话 ID |
| `command_mode` | boolean | ✅ | 是否启用指令模式 |
| **`context_ids`** ⭐ | string[] | 否 | 用户选中的知识源 ID 列表（来自左侧拖拽或选择） |

**当前响应格式**：
```json
{
  "answer": "根据您提供的文档...",
  "mode": "rag",
  "action": "chat"
}
```

**扩展后的响应格式**（新增字段）：
```json
{
  "answer": "根据您提供的文档，核心观点如下...",
  "mode": "rag",
  "action": "chat",
  "references": [
    {"id": "kb-prod-001", "title": "产品手册 v2.0", "url": ""},
    {"id": "kb-fin-002", "title": "财务年报 2025", "url": ""}
  ],
  "memory_updates": [
    "用户偏好中文技术术语的英文对应",
    "用户关注产品与财务交叉领域"
  ]
}
```

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| `answer` | string | ✅ | AI 回答（Markdown 格式） |
| `mode` | string | ✅ | 实际使用的模式 |
| `action` | string | 否 | `"chat"`（普通对话）或其他指令动作 |
| **`references`** ⭐ | object[] | 否 | RAG 引用的知识来源列表，前端渲染为引用链接 |
| `references[].id` | string | 否 | 来源 ID（可关联知识库映射） |
| `references[].title` | string | 否 | 来源显示名称 |
| `references[].url` | string | 否 | 来源链接（可选） |
| **`memory_updates`** ⭐ | string[] | 否 | AI 自动提取的记忆片段，前端存入「记忆库」 |

---

## 3. 新增接口需求（建议优先实现）

### 3.1 用户 AI 收藏 ⭐ 新增
```
GET    /api/v1/ai/favorites
POST   /api/v1/ai/favorites
DELETE /api/v1/ai/favorites/{id}
```
**说明**：用户收藏的知识项（常用）。当前前端使用 localStorage，跨设备无法同步。

**POST 请求体**：
```json
{
  "kind": "kb",
  "name": "产品手册",
  "ref_id": "kb-prod-001",
  "resource_type": "dataset"
}
```

**响应**：
```json
{
  "id": "fav_001",
  "kind": "kb",
  "name": "产品手册",
  "ref_id": "kb-prod-001",
  "resource_type": "dataset",
  "created_at": "2026-08-10T16:00:00Z"
}
```

### 3.2 用户 AI 模板 ⭐ 新增
```
GET    /api/v1/ai/templates
POST   /api/v1/ai/templates
PATCH  /api/v1/ai/templates/{id}
DELETE /api/v1/ai/templates/{id}
```
**说明**：用户创建的 prompt 模板（经验与方法）。当前前端使用 localStorage。

**POST 请求体**：
```json
{
  "name": "周报生成器",
  "content": "请根据 {{文件}} 生成本周工作总结，重点关注 {{关注点}}"
}
```

### 3.3 用户 AI 记忆 ⭐ 新增
```
GET    /api/v1/ai/memory
DELETE /api/v1/ai/memory/{id}
```
**说明**：AI 自动提取的用户偏好记忆（记忆库）。当前通过 `memory_updates` 在聊天响应中返回，前端存 localStorage。

**响应**：
```json
{
  "items": [
    {
      "id": "mem_001",
      "content": "用户偏好中文技术术语的英文对应",
      "session_id": "s_123",
      "created_at": "2026-08-10T15:30:00Z",
      "source": "chat"
    }
  ]
}
```

### 3.4 用户回收站 ⭐ 新增
```
GET    /api/v1/ai/trash
POST   /api/v1/ai/trash/restore/{id}
DELETE /api/v1/ai/trash/{id}
```
**说明**：软删除的知识项、会话等（回收站）。当前前端使用 localStorage，30 天自动清理。

---

## 4. 低优先级接口（可延后）

### 4.1 用户 AI 链接 ⭐
```
GET    /api/v1/ai/links
POST   /api/v1/ai/links
DELETE /api/v1/ai/links/{id}
```
**说明**：用户自行添加的外部链接。当前前端使用 localStorage。

### 4.2 用户 AI 面板偏好 ⭐
```
GET    /api/v1/ai/preferences
PUT    /api/v1/ai/preferences
```
**说明**：左侧面板宽度、会话面板折叠状态等 UI 偏好。当前前端使用 localStorage。

---

## 5. 接口实现优先级

| 优先级 | 接口 | 影响 |
|---|---|---|
| **P0 立即** | `POST /api/v1/knowledge/chat` 扩展 `context_ids` + `references` + `memory_updates` | 核心 RAG 功能依赖 |
| **P1 高** | `CRUD /api/v1/ai/favorites`、`/ai/templates` | 跨设备同步，提升体验 |
| **P2 中** | `CRUD /api/v1/ai/memory`、`/ai/trash` | 补充完整功能闭环 |
| **P3 低** | `CRUD /api/v1/ai/links`、`/ai/preferences` | 当前 localStorage 可满足需求 |

---

## 6. 前端 localStorage 降级策略

所有 P1-P3 接口在前端均有 localStorage 降级实现。当后端接口不可用时（网络错误/502），数据存储在用户浏览器中，UI 功能正常。后端接口可用后，逐步迁移到服务端持久化。
