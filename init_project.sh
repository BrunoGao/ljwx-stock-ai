#!/bin/bash
set -e

PROJECT_NAME="ljwx-stock-ai"
echo "🚀 Initializing $PROJECT_NAME ..."

# --- Create folder structure ---
mkdir -p apps/{data_collector,ai_recommender,backtest_engine,report_service,dashboard_api,gateway}
mkdir -p orchestration/langgraph/projects/stock_ai/{config,flows,scripts}
mkdir -p observability/{prometheus,grafana/dashboards}
mkdir -p db/{init_sql,migrations}
mkdir -p infra
mkdir -p docs

# --- Create .env template ---
cat > .env <<'EOF'
TUSHARE_TOKEN=your_tushare_token_here
POSTGRES_USER=stock
POSTGRES_PASSWORD=stock123
POSTGRES_DB=stock_ai
EOF

# --- Create docker-compose.yml ---
cat > infra/docker-compose.yml <<'EOF'
version: "3.9"
services:
  postgres:
    image: timescale/timescaledb:latest-pg16
    environment:
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    ports: ["5432:5432"]
    volumes:
      - ../db/init_sql:/docker-entrypoint-initdb.d
      - pg_data:/var/lib/postgresql/data

  data_collector:
    build: ../apps/data_collector
    environment:
      - TUSHARE_TOKEN=${TUSHARE_TOKEN}
      - DB_URL=postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@postgres:5432/${POSTGRES_DB}
    depends_on: [postgres]
    ports: ["5001:5001"]

  ai_recommender:
    build: ../apps/ai_recommender
    environment:
      - DB_URL=postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@postgres:5432/${POSTGRES_DB}
    depends_on: [postgres]
    ports: ["5002:5002"]

  backtest_engine:
    build: ../apps/backtest_engine
    depends_on: [postgres]
    ports: ["5003:5003"]

  report_service:
    build: ../apps/report_service
    depends_on: [postgres]
    ports: ["5004:5004"]

  langgraph:
    image: langgraph/langgraph:latest
    volumes:
      - ../orchestration/langgraph/projects/stock_ai:/workspace/stock_ai
    ports: ["8080:8080"]

  prometheus:
    image: prom/prometheus
    volumes:
      - ../observability/prometheus/prometheus.yml:/etc/prometheus/prometheus.yml
    ports: ["9090:9090"]

  grafana:
    image: grafana/grafana:latest
    ports: ["3000:3000"]
    volumes:
      - ../observability/grafana:/etc/grafana/provisioning

volumes:
  pg_data:
EOF

# --- Create PostgreSQL init script ---
cat > db/init_sql/init_sql.sql <<'EOF'
CREATE EXTENSION IF NOT EXISTS timescaledb;

CREATE TABLE t_stock_daily (
  id BIGSERIAL PRIMARY KEY,
  symbol VARCHAR(20),
  trade_date DATE,
  open DOUBLE PRECISION,
  close DOUBLE PRECISION,
  high DOUBLE PRECISION,
  low DOUBLE PRECISION,
  volume BIGINT,
  amount DOUBLE PRECISION,
  source VARCHAR(20),
  create_time TIMESTAMP DEFAULT now()
);

CREATE TABLE t_stock_minute (
  id BIGSERIAL PRIMARY KEY,
  symbol VARCHAR(20),
  ts TIMESTAMPTZ,
  open DOUBLE PRECISION,
  close DOUBLE PRECISION,
  high DOUBLE PRECISION,
  low DOUBLE PRECISION,
  volume BIGINT,
  source VARCHAR(20),
  create_time TIMESTAMP DEFAULT now()
);
SELECT create_hypertable('t_stock_minute','ts',if_not_exists => TRUE);

CREATE TABLE t_ai_recommend (
  id BIGSERIAL PRIMARY KEY,
  run_id VARCHAR(50),
  symbol VARCHAR(20),
  recommend_date DATE,
  model_name VARCHAR(100),
  recommend_data JSONB,
  create_time TIMESTAMP DEFAULT now()
);

CREATE TABLE t_backtest_result (
  id BIGSERIAL PRIMARY KEY,
  run_id VARCHAR(50),
  metric JSONB,
  curve JSONB,
  start_date DATE,
  end_date DATE,
  create_time TIMESTAMP DEFAULT now()
);

CREATE TABLE t_run_trace (
  id BIGSERIAL PRIMARY KEY,
  run_id VARCHAR(50),
  node_id VARCHAR(50),
  start_time TIMESTAMP,
  end_time TIMESTAMP,
  duration FLOAT,
  status VARCHAR(20),
  message TEXT
);

CREATE TABLE t_run_audit (
  id BIGSERIAL PRIMARY KEY,
  run_id VARCHAR(50),
  params JSONB,
  metrics JSONB,
  report_uri TEXT,
  model_name VARCHAR(50),
  created_at TIMESTAMP DEFAULT now()
);
EOF

# --- Create LangGraph flow config ---
cat > orchestration/langgraph/projects/stock_ai/flows/stock_ai_flow.yaml <<'EOF'
flow:
  name: "Stock AI FullCycle"
  nodes:
    - id: fetch
      type: http
      endpoint: "http://data_collector:5001/fetch"
      method: POST
      next: recommend

    - id: recommend
      type: http
      endpoint: "http://ai_recommender:5002/recommend"
      method: POST
      next: backtest

    - id: backtest
      type: http
      endpoint: "http://backtest_engine:5003/backtest/run"
      method: POST
      next: report

    - id: report
      type: http
      endpoint: "http://report_service:5004/report/generate"
      method: POST
      next: audit

    - id: audit
      type: python
      script: "scripts/write_audit.py"
EOF

# --- Minimal Prometheus config ---
cat > observability/prometheus/prometheus.yml <<'EOF'
global:
  scrape_interval: 10s
scrape_configs:
  - job_name: 'stock-ai'
    static_configs:
      - targets: ['data_collector:5001','ai_recommender:5002','backtest_engine:5003']
EOF

# --- Initial README ---
cat > README.md <<'EOF'
# LJWX Stock AI v2.0

企业级 AI 股票推荐与回测平台。
- 📊 数据源: Tushare + 财经网站爬虫
- 🐘 数据库: PostgreSQL + TimescaleDB
- 🧠 编排: LangGraph
- 📈 监控: Prometheus + Grafana

## 启动
```bash
docker compose -f infra/docker-compose.yml up -d