# LJWX Stock AI 2.0 - API 接口规范

## API 设计原则

### RESTful 设计
- 使用标准 HTTP 方法（GET, POST, PUT, DELETE）
- 资源导向的 URL 设计
- 统一的响应格式
- 适当的 HTTP 状态码

### 通用规范
- **Base URL**: `http://localhost:45000/api`
- **Content-Type**: `application/json`
- **字符编码**: UTF-8
- **时间格式**: ISO 8601 (`YYYY-MM-DDTHH:mm:ssZ`)
- **分页**: 使用 `page` 和 `size` 参数

### 统一响应格式
```json
{
  "code": 200,
  "message": "success",
  "data": {},
  "timestamp": "2025-11-03T12:00:00Z",
  "request_id": "req_123456789"
}
```

### 错误响应格式
```json
{
  "code": 400,
  "message": "Invalid parameters",
  "error": {
    "type": "ValidationError",
    "details": [
      {
        "field": "symbol",
        "message": "Invalid stock symbol format"
      }
    ]
  },
  "timestamp": "2025-11-03T12:00:00Z",
  "request_id": "req_123456789"
}
```

## Gateway API (端口 45000)

### 1. 执行完整流程
```http
POST /api/run
```

**请求体**:
```json
{
  "project": "stock_ai",
  "symbols": ["600519.SZ", "000858.SZ"],
  "start_date": "2023-01-01",
  "end_date": "2023-12-31",
  "rebalance": "M",
  "strategy": "ai_topk",
  "k": 10,
  "initial_capital": 1000000,
  "benchmark": "000300.SH"
}
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "run_id": "2025-11-03T12:00:00Z-stockai-abc123",
    "status": "running",
    "estimated_duration": 1800
  }
}
```

### 2. 查询运行状态
```http
GET /api/runs/{run_id}
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "run_id": "2025-11-03T12:00:00Z-stockai-abc123",
    "status": "completed",
    "progress": 100,
    "start_time": "2025-11-03T12:00:00Z",
    "end_time": "2025-11-03T12:28:45Z",
    "current_node": "done",
    "metrics": {
      "total_return": 0.1523,
      "annualized_return": 0.1456,
      "max_drawdown": -0.0823,
      "sharpe_ratio": 1.23,
      "win_rate": 0.65
    },
    "report_url": "/api/reports/2025-11-03T12:00:00Z-stockai-abc123"
  }
}
```

### 3. 获取运行历史
```http
GET /api/runs?page=1&size=20&status=completed
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "total": 156,
    "page": 1,
    "size": 20,
    "items": [
      {
        "run_id": "2025-11-03T12:00:00Z-stockai-abc123",
        "project": "stock_ai",
        "status": "completed",
        "start_time": "2025-11-03T12:00:00Z",
        "duration": 1725,
        "symbols_count": 10,
        "total_return": 0.1523
      }
    ]
  }
}
```

### 4. 股票基础信息
```http
GET /api/symbols?q=贵州茅台&market=SZ&industry=白酒
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "total": 1,
    "items": [
      {
        "symbol": "600519.SZ",
        "name": "贵州茅台",
        "market": "SZ",
        "industry": "白酒",
        "list_date": "2001-08-27",
        "total_shares": 1256197800,
        "circulating_shares": 1256197800,
        "is_active": true
      }
    ]
  }
}
```

### 5. 交易日历
```http
GET /api/calendar?start_date=2024-01-01&end_date=2024-12-31&market=SZ
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "trading_days": [
      "2024-01-02",
      "2024-01-03",
      "2024-01-04"
    ],
    "holidays": [
      {
        "date": "2024-01-01",
        "name": "元旦",
        "is_trading": false
      }
    ]
  }
}
```

## Data Collector API (端口 45001)

### 1. 获取日线数据
```http
POST /api/fetch/daily
```

**请求体**:
```json
{
  "symbols": ["600519.SZ", "000858.SZ"],
  "start_date": "2023-01-01",
  "end_date": "2023-12-31",
  "fields": ["open", "high", "low", "close", "volume", "amount"],
  "adjust": "qfq" // qfq: 前复权, hfq: 后复权, none: 不复权
}
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "run_id": "fetch_20251103_001",
    "total_rows": 488,
    "symbols_count": 2,
    "date_range": {
      "start_date": "2023-01-03",
      "end_date": "2023-12-29"
    },
    "data": [
      {
        "symbol": "600519.SZ",
        "trade_date": "2023-01-03",
        "open": 1725.00,
        "high": 1740.00,
        "low": 1710.01,
        "close": 1720.00,
        "volume": 2003456,
        "amount": 3441234567.00
      }
    ]
  }
}
```

### 2. 获取分钟数据
```http
POST /api/fetch/minute
```

**请求体**:
```json
{
  "symbol": "600519.SZ",
  "trade_date": "2024-11-01",
  "freq": "1min" // 1min, 5min, 15min, 30min, 60min
}
```

### 3. 获取财务数据
```http
POST /api/fetch/financial
```

**请求体**:
```json
{
  "symbols": ["600519.SZ"],
  "report_type": "Q3", // Q1, Q2, Q3, Q4, A
  "year": 2024
}
```

### 4. 获取公告数据
```http
POST /api/fetch/announcements
```

**请求体**:
```json
{
  "symbols": ["600519.SZ"],
  "start_date": "2024-10-01",
  "end_date": "2024-11-01",
  "announcement_type": "重大事项" // 可选
}
```

### 5. 数据更新状态
```http
GET /api/status
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "last_daily_update": "2024-11-01T15:00:00Z",
    "last_minute_update": "2024-11-01T15:00:00Z",
    "daily_data_count": 1250000,
    "minute_data_count": 15000000,
    "api_calls_today": 14500,
    "api_limit": 20000,
    "next_update_time": "2024-11-02T09:00:00Z"
  }
}
```

## AI Recommender API (端口 45002)

### 1. 股票推荐
```http
POST /api/recommend
```

**请求体**:
```json
{
  "run_id": "2025-11-03T12:00:00Z-stockai-abc123",
  "symbols": ["600519.SZ", "000858.SZ", "002415.SZ"],
  "strategy": "ai_topk",
  "k": 5,
  "lookback_days": 60,
  "model_type": "ensemble", // single, ensemble
  "features": [
    "technical",
    "fundamental",
    "sentiment",
    "sector"
  ]
}
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "run_id": "2025-11-03T12:00:00Z-stockai-abc123",
    "model_name": "qwen2.5-coder",
    "model_version": "v2.1.0",
    "recommendations": [
      {
        "symbol": "600519.SZ",
        "weight": 0.25,
        "score": 0.85,
        "confidence": 0.92,
        "reason": "基本面稳健，ROE连续3年提升，近期机构关注度较高",
        "features": {
          "technical_score": 0.78,
          "fundamental_score": 0.92,
          "sentiment_score": 0.85,
          "sector_momentum": 0.88
        },
        "risk_level": "medium"
      }
    ],
    "summary": {
      "total_symbols": 5,
      "avg_score": 0.76,
      "avg_confidence": 0.84,
      "risk_distribution": {
        "high": 1,
        "medium": 3,
        "low": 1
      }
    }
  }
}
```

### 2. 批量推荐
```http
POST /api/recommend/batch
```

**请求体**:
```json
{
  "universe": ["000300.SH"], // 基准指数成分股
  "exclude": ["ST股", "停牌股"],
  "filters": {
    "market_cap_min": 10000000000, // 100亿
    "pe_max": 50,
    "sector": ["白酒", "医药"]
  },
  "strategy": "ai_topk",
  "k": 20
}
```

### 3. 推荐解释
```http
GET /api/recommend/explain/{run_id}/{symbol}
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "symbol": "600519.SZ",
    "recommendation": {
      "weight": 0.25,
      "score": 0.85,
      "confidence": 0.92
    },
    "explanation": {
      "summary": "贵州茅台获得高推荐主要基于以下因素：",
      "factors": [
        {
          "factor": "盈利能力",
          "weight": 0.3,
          "value": "ROE 25.6%，连续3年提升",
          "impact": "positive"
        },
        {
          "factor": "估值水平",
          "weight": 0.2,
          "value": "PE 32.5倍，处于历史中位数",
          "impact": "neutral"
        }
      ],
      "technical_analysis": "价格突破60日均线，成交量温和放大",
      "risk_factors": [
        "白酒行业增速放缓",
        "估值相对较高"
      ]
    }
  }
}
```

## Backtest Engine API (端口 45003)

### 1. 运行回测
```http
POST /api/backtest/run
```

**请求体**:
```json
{
  "run_id": "2025-11-03T12:00:00Z-stockai-abc123",
  "strategy": "ai_weighted",
  "symbols": ["600519.SZ", "000858.SZ"],
  "start_date": "2023-01-01",
  "end_date": "2023-12-31",
  "initial_capital": 1000000,
  "rebalance": "M",
  "weights": {
    "600519.SZ": 0.6,
    "000858.SZ": 0.4
  },
  "cost": {
    "commission": 0.0003,
    "slippage": 0.0001
  },
  "benchmark": "000300.SH"
}
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "run_id": "2025-11-03T12:00:00Z-stockai-abc123",
    "strategy": "ai_weighted",
    "backtest_id": "bt_20251103_001",
    "metrics": {
      "initial_capital": 1000000.00,
      "final_capital": 1152300.00,
      "total_return": 0.1523,
      "annualized_return": 0.1456,
      "max_drawdown": -0.0823,
      "sharpe_ratio": 1.23,
      "sortino_ratio": 1.67,
      "win_rate": 0.65,
      "profit_loss_ratio": 1.45,
      "volatility": 0.1823,
      "beta": 0.85,
      "alpha": 0.0234,
      "tracking_error": 0.0892
    },
    "curve": [
      {
        "date": "2023-01-03",
        "portfolio_value": 1000000.00,
        "benchmark_value": 1000000.00,
        "cumulative_return": 0.0000
      }
    ],
    "positions": [
      {
        "date": "2023-01-03",
        "symbol": "600519.SZ",
        "shares": 350,
        "weight": 0.6,
        "price": 1714.29,
        "market_value": 600000.00
      }
    ],
    "trades": [
      {
        "date": "2023-01-03",
        "symbol": "600519.SZ",
        "action": "buy",
        "shares": 350,
        "price": 1714.29,
        "amount": 600001.50,
        "commission": 180.00
      }
    ]
  }
}
```

### 2. 回测对比
```http
POST /api/backtest/compare
```

**请求体**:
```json
{
  "backtest_ids": [
    "bt_20251103_001",
    "bt_20251102_001"
  ],
  "metrics": [
    "total_return",
    "sharpe_ratio",
    "max_drawdown",
    "win_rate"
  ]
}
```

### 3. 回测报告
```http
GET /api/backtest/report/{backtest_id}
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "backtest_id": "bt_20251103_001",
    "executive_summary": {
      "total_return": 15.23%",
      "annualized_return": 14.56%",
      "max_drawdown": "-8.23%",
      "sharpe_ratio": 1.23,
      "vs_benchmark": "+3.45%"
    },
    "risk_analysis": {
      "var_95": -0.0234,
      "cvar_95": -0.0345,
      "turnover": 0.65,
      "concentration": 0.35
    },
    "monthly_returns": [
      {
        "month": "2023-01",
        "return": 0.0234,
        "benchmark_return": 0.0156
      }
    ]
  }
}
```

## Report Service API (端口 45004)

### 1. 生成报告
```http
POST /api/report/generate
```

**请求体**:
```json
{
  "run_id": "2025-11-03T12:00:00Z-stockai-abc123",
  "report_type": "comprehensive", // summary, comprehensive, detailed
  "format": ["markdown", "pdf"],
  "template": "standard", // standard, detailed, custom
  "language": "zh-CN",
  "include_sections": [
    "executive_summary",
    "strategy_overview",
    "performance_analysis",
    "risk_analysis",
    "recommendations",
    "appendix"
  ]
}
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "report_id": "report_20251103_001",
    "run_id": "2025-11-03T12:00:00Z-stockai-abc123",
    "status": "generating",
    "estimated_time": 300,
    "formats": {
      "markdown": {
        "status": "completed",
        "url": "/api/reports/report_20251103_001.md"
      },
      "pdf": {
        "status": "processing",
        "url": "/api/reports/report_20251103_001.pdf"
      }
    }
  }
}
```

### 2. 获取报告
```http
GET /api/reports/{report_id}
```

**响应**: 返回对应格式的报告文件

### 3. 报告模板管理
```http
GET /api/templates
POST /api/templates
PUT /api/templates/{template_id}
DELETE /api/templates/{template_id}
```

## Dashboard API (端口 45005)

### 1. 仪表盘数据
```http
GET /api/dashboard/overview
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "summary": {
      "total_runs": 156,
      "success_rate": 0.945,
      "avg_return": 0.1234,
      "avg_sharpe": 1.12
    },
    "recent_runs": [
      {
        "run_id": "2025-11-03T12:00:00Z-stockai-abc123",
        "status": "completed",
        "return": 0.1523,
        "sharpe": 1.23
      }
    ],
    "top_performers": [
      {
        "symbol": "600519.SZ",
        "avg_weight": 0.15,
        "success_rate": 0.78,
        "avg_return": 0.0234
      }
    ]
  }
}
```

### 2. 图表数据
```http
GET /api/dashboard/charts/{chart_type}
```

**支持的图表类型**:
- `performance_trend`: 性能趋势
- `risk_return_scatter`: 风险收益散点图
- `sector_allocation`: 行业配置
- `factor_exposure`: 因子暴露

### 3. 实时监控
```http
GET /api/dashboard/monitoring
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "system_status": "healthy",
    "active_runs": 2,
    "queue_length": 0,
    "avg_duration": 1523,
    "error_rate": 0.023,
    "services": {
      "data_collector": "healthy",
      "ai_recommender": "healthy",
      "backtest_engine": "healthy",
      "report_service": "healthy"
    }
  }
}
```

## 错误码定义

| 错误码 | 说明 | HTTP状态码 |
|--------|------|------------|
| 200 | 成功 | 200 |
| 400 | 请求参数错误 | 400 |
| 401 | 未授权 | 401 |
| 403 | 禁止访问 | 403 |
| 404 | 资源不存在 | 404 |
| 409 | 资源冲突 | 409 |
| 429 | 请求频率限制 | 429 |
| 500 | 服务器内部错误 | 500 |
| 503 | 服务不可用 | 503 |

## 限流与配额

### API 限流
- **默认限流**: 100 请求/分钟
- **批量操作**: 10 请求/分钟
- **报告生成**: 5 请求/小时

### 配额管理
```http
GET /api/quota
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "daily_limit": 10000,
    "daily_used": 2340,
    "monthly_limit": 200000,
    "monthly_used": 45600,
    "reset_time": "2024-11-02T00:00:00Z"
  }
}
```

## 版本控制

### API 版本
- **当前版本**: v1.0
- **版本策略**: URL 路径版本控制 (`/api/v1/...`)
- **向后兼容**: 保持至少 2 个主版本兼容

### 版本信息
```http
GET /api/version
```

**响应**:
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "api_version": "1.0.0",
    "build_version": "20251103.001",
    "deploy_time": "2025-11-03T10:00:00Z",
    "supported_versions": ["1.0", "0.9"],
    "deprecation_notice": null
  }
}
```