# 驾驶舱 (Cockpit) — 后端接口需求

> 当前阶段驾驶舱全部使用前端 localStorage 占位数据，不调用以下接口。
> 本文档整理各模块理论对应的后端 API，供后续后端开发参考。

## 接口总览

| 模块 | 推荐接口 | 方法 | 说明 |
|------|---------|------|------|
| KPI 指标卡片 | `/api/v1/dashboard/kpi` | GET | 返回 5 类经营指标的实时数据 |
| 智能决策列表 | `/api/v1/dashboard/decisions` | GET | 返回决策条目（含标题、进度百分比、状态） |
| 待办文件列表 | `/api/v1/documents?filter=pending` | GET | 返回标记为"待处理"状态的文件列表 |
| 收藏文件 | `/api/v1/user/favorites` | GET / PUT | 用户收藏的文件 ID 列表 |
| 常用功能入口 | `/api/v1/user/shortcuts` | GET / PUT | 用户自定义的快捷入口列表 |
| 驾驶舱布局 | `/api/v1/user/layout` | GET / PUT | 卡片可见性 + 排序配置 |

---

## 1. KPI 指标卡片

### GET /api/v1/dashboard/kpi

返回所有 KPI 卡片的指标数据。

**响应格式：**

```json
{
  "business": {
    "title": "经营数据",
    "metrics": [
      { "label": "年度营收目标完成率", "value": "68%", "trend": "up", "trend_text": "+12%" },
      { "label": "本月合同金额", "value": "¥1,280万", "trend": "up", "trend_text": "+8%" },
      { "label": "应收超期", "value": "23笔", "trend": "down", "trend_text": "−5%" },
      { "label": "成本利润率", "value": "21.4%", "trend": "up", "trend_text": "+1.8pt" }
    ],
    "detail": [
      { "label": "Q1 营收", "value": "¥3,420万" },
      { "label": "Q2 营收", "value": "¥4,180万" }
    ]
  },
  "staff": {},
  "market": {},
  "production": {},
  "other": {}
}
```

**字段说明：**
- `trend`: `"up"` 上升 / `"down"` 下降
- `trend_text`: 趋势变化描述文本
- `detail`: 卡片展开后的详细数据行

---

## 2. 智能决策列表

### GET /api/v1/dashboard/decisions

返回智能决策跟踪条目列表。

**响应格式：**

```json
{
  "items": [
    {
      "id": 1,
      "title": "Q3 预算审批流程优化",
      "progress": 65,
      "status": "processing"
    },
    {
      "id": 2,
      "title": "供应链数字化转型方案",
      "progress": 30,
      "status": "pending"
    }
  ]
}
```

**字段说明：**
- `progress`: 进度百分比 (0–100)
- `status`: `"pending"` 待处理 / `"processing"` 处理中 / `"done"` 已处理

---

## 3. 待办文件列表

### GET /api/v1/documents?filter=pending

复用现有文档接口，增加 `filter=pending` 参数。

```json
{
  "documents": [
    {
      "id": 101,
      "file_type": "PDF",
      "name": "Q3经营分析报告.pdf",
      "location": "/经营部",
      "owner": "张三",
      "updated_at": "2026-08-09T14:30:00Z",
      "status": "pending"
    }
  ]
}
```

---

## 4. 收藏文件

### GET /api/v1/user/favorites → `{ "favorites": ["101", "205"] }`
### PUT /api/v1/user/favorites ← `{ "favorites": ["101", "205", "318"] }`

---

## 5. 常用功能入口

### GET /api/v1/user/shortcuts

```json
{
  "entries": [
    { "title": "项目管理系统", "desc": "PM 工具入口", "tone": "app-blue", "url": "https://pm.example.com" }
  ]
}
```

### PUT /api/v1/user/shortcuts

全量更新自定义入口列表，请求体同上。

---

## 6. 驾驶舱布局

### GET /api/v1/user/layout → `{ "kpi_order": ["business","staff","market","production","other"], "kpi_visible": [...], "task_range": "week" }`
### PUT /api/v1/user/layout ← 同上

---

## 当前前端存储方案

| 功能 | localStorage Key | 默认值 |
|------|-----------------|--------|
| 卡片布局 | `collab-cockpit-layout` | `["business","staff","market","production","other"]` |
| 任务时间范围 | `collab-cockpit-task-range` | `"week"` |
| 收藏文件 | `collab-cockpit-favorites` | `[]` |
| 自定义入口 | `collab-cockpit-entries` | `[]` |

所有 key 均已通过 `_saveScoped` / `_loadScoped` 做用户隔离（key 后缀 `:userId`）。
