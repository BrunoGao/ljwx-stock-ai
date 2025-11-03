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
