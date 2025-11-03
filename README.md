# LJWX Stock AI v2.0

企业级 AI 股票推荐与回测平台。
- 📊 数据源: Tushare + 财经网站爬虫
- 🐘 数据库: PostgreSQL + TimescaleDB
- 🧠 编排: LangGraph
- 📈 监控: Prometheus + Grafana

## 启动
```bash
docker compose -f infra/docker-compose.yml up -d
