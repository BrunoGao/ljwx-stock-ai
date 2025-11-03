#!/bin/bash
set -e

echo "🚀 正在创建 ai-bluebook 文档结构..."

mkdir -p docs/ai-bluebook/{04_SERVICE_TASKS,05_PROMPTS}

# --- 00_PROJECT_OVERVIEW.md ---
cat > docs/ai-bluebook/00_PROJECT_OVERVIEW.md <<'EOF'
# LJWX Stock AI v2.0 - 项目总览
构建一个企业级 AI 股票推荐与回测平台，实现数据采集→AI推荐→回测→报告→监控的全自动闭环。

## 技术栈
- Orchestration: LangGraph
- AI Layer: Qwen / DeepSeek via Ollama
- Database: PostgreSQL + TimescaleDB
- Monitoring: Prometheus + Grafana
- Web Layer: FastAPI 微服务架构
- CI/CD: GitLab + Harbor + Docker Compose

## 设计原则
- 模块化：每个服务独立构建与测试
- 可观测：所有节点记录 run_id、metrics
- 可复现：数据/参数/代码版本一致性
- 可解释：AI输出具备上下文说明
EOF

# --- 01_ARCHITECTURE_SPEC.md ---
cat > docs/ai-bluebook/01_ARCHITECTURE_SPEC.md <<'EOF'
# 系统架构说明

## 服务分层
| 模块 | 说明 |
|------|------|
| data_collector | 从 Tushare 与财经网站爬取行情与公告 |
| ai_recommender | 调用 Qwen 模型进行股票推荐 |
| backtest_engine | 基于 Backtrader 的回测模块 |
| report_service | 生成 Markdown + PDF 报告 |
| dashboard_api | 提供聚合指标接口给 Grafana |
| gateway | 对外统一入口（REST API） |

## 编排流程
LangGraph flow: fetch → recommend → backtest → report → audit

## 可观测性
- Prometheus metrics
- t_run_trace / t_run_audit 表记录全流程状态
EOF

# --- 02_DATA_MODEL.md ---
cat > docs/ai-bluebook/02_DATA_MODEL.md <<'EOF'
# 数据模型定义

### 表 t_stock_daily
symbol, trade_date, open, close, high, low, volume, amount, source

### 表 t_company_announcement
symbol, title, pub_date, url, summary

### 表 t_ai_recommend
run_id, symbol, recommend_data(JSONB)

### 表 t_backtest_result
run_id, metric(JSONB), curve(JSONB)

### 表 t_run_trace / t_run_audit
用于全流程追踪与审计。
EOF

# --- 03_API_CONTRACTS.md ---
cat > docs/ai-bluebook/03_API_CONTRACTS.md <<'EOF'
# API 契约定义

### Node: data_collector.fetch
Input: {symbols[], start_date, end_date}
Output: {run_id, rows}
Next: ai_recommender.recommend

### Node: ai_recommender.recommend
Input: {run_id, symbols, price_data}
Output: 推荐结果(JSONB)，写入 t_ai_recommend

### Node: backtest_engine.backtest
Input: {run_id, symbols, weights}
Output: 回测指标与收益曲线(JSONB)

### Node: report_service.report
Input: {run_id}
Output: Markdown 报告 URI, 更新 t_run_audit
EOF

# --- 04_SERVICE_TASKS ---
cat > docs/ai-bluebook/04_SERVICE_TASKS/T01_data_collector.md <<'EOF'
# T01 Data Collector 实现任务
采集 Tushare 行情 + 财经公告数据并写入 PostgreSQL。
输入: POST /fetch {"symbol":"600519.SZ"}
输出: {"status":"ok","rows":123,"run_id":"2025-11-03-stockai-001"}
依赖: tushare, requests, sqlalchemy, pandas
EOF

cat > docs/ai-bluebook/04_SERVICE_TASKS/T02_ai_recommender.md <<'EOF'
# T02 AI Recommender 实现任务
基于历史行情调用 Qwen 模型生成推荐。
输入: {"run_id":"2025-11-03-stockai-001","symbols":["600519.SZ"]}
输出: {"symbol":"600519.SZ","score":0.82}
EOF

cat > docs/ai-bluebook/04_SERVICE_TASKS/T03_backtest_engine.md <<'EOF'
# T03 Backtest Engine 实现任务
读取推荐结果并运行 Backtrader 回测。
输出: {"sharpe":1.5,"mdd":-0.08,"annualized":0.32}
EOF

cat > docs/ai-bluebook/04_SERVICE_TASKS/T04_report_service.md <<'EOF'
# T04 Report Service 实现任务
根据回测结果生成 Markdown + PDF 报告，写入 t_run_audit。
EOF

cat > docs/ai-bluebook/04_SERVICE_TASKS/T05_prometheus_metrics.md <<'EOF'
# T05 Prometheus Metrics 实现任务
每个服务暴露 /metrics 接口，导出 service_requests_total, duration_seconds 等指标。
EOF

cat > docs/ai-bluebook/04_SERVICE_TASKS/T06_end_to_end_test.md <<'EOF'
# T06 End-to-End 测试任务
验证从 data_collector → ai_recommender → backtest_engine → report_service 全链路是否可用。
EOF

# --- 05_PROMPTS ---
cat > docs/ai-bluebook/05_PROMPTS/P01_service_impl.prompt.md <<'EOF'
你是 LJWX Stock AI 项目的实现工程师。
请读取当前任务文件 (TXX_xxx.md)，严格按照任务定义实现代码：
- 使用 FastAPI 实现服务；
- 数据库访问用 SQLAlchemy；
- 所有配置来自 .env；
- 暴露 /health 与 /metrics；
- 输出完整代码（包含 main.py, routers, tests）。
EOF

cat > docs/ai-bluebook/05_PROMPTS/P02_integration_test.prompt.md <<'EOF'
请为 LJWX Stock AI 项目生成一组 pytest 集成测试，
覆盖：
- 各服务接口；
- 数据库写入验证；
- LangGraph 流程执行；
- Prometheus 指标存在性。
EOF

# --- 打包 zip ---
cd docs
zip -r ai-bluebook.zip ai-bluebook >/dev/null
cd ..
echo "✅ 已生成 docs/ai-bluebook.zip"
echo "路径: $(pwd)/docs/ai-bluebook.zip"