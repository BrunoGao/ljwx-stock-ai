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
