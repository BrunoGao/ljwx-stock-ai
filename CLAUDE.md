# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

LJWX Stock AI v2.0 is an enterprise-level AI stock recommendation and backtesting platform that implements a fully automated closed-loop of data collection → AI recommendation → backtesting → reporting → monitoring.

## Architecture

The system follows a microservices architecture orchestrated by LangGraph with the following core services:

- **data_collector** (port 45001): Fetches market data from Tushare and financial announcements
- **ai_recommender** (port 45002): Uses Qwen/DeepSeek models via Ollama for stock recommendations
- **backtest_engine** (port 45003): Backtrader-based backtesting module
- **report_service** (port 45004): Generates Markdown + PDF reports
- **dashboard_api**: Provides aggregated metrics for Grafana
- **gateway**: Unified REST API entry point

The LangGraph workflow follows: `fetch → recommend → backtest → report → audit`

## Development Commands

### Infrastructure
```bash
# Start all services with Docker Compose
docker compose -f infra/docker-compose.yml up -d

# Stop all services
docker compose -f infra/docker-compose.yml down
```

### Testing
```bash
# Run all tests
pytest

# Run specific test file
pytest tests/test_services.py

# Run performance tests
pytest tests/test_perf.py
```

## Key Design Principles

- **Modular**: Each service is independently built and tested
- **Observable**: All nodes record run_id and metrics
- **Reproducible**: Data/parameter/code version consistency
- **Explainable**: AI outputs include contextual explanations

## Data Model

Core database tables (PostgreSQL + TimescaleDB):
- `t_stock_daily`: Symbol, trade_date, OHLCV data, source
- `t_company_announcement`: Company announcements and summaries
- `t_ai_recommend`: AI recommendations with JSONB data
- `t_backtest_result`: Backtest metrics and curves (JSONB)
- `t_run_trace` / `t_run_audit`: Full workflow tracing and auditing

## Configuration

Environment variables in `.env`:
- `TUSHARE_TOKEN`: Tushare API token for market data
- `POSTGRES_USER`: Database user (default: stock)
- `POSTGRES_PASSWORD`: Database password (default: stock123)
- `POSTGRES_DB`: Database name (default: stock_ai)

## Service Ports

- PostgreSQL: 5432
- data_collector: 45001
- ai_recommender: 45002
- backtest_engine: 45003
- report_service: 45004
- LangGraph Studio: 48080 (external) → 8080 (container)
- Prometheus: 49090 (external) → 9090 (container)
- Grafana: 43000 (external) → 3000 (container)

## Monitoring & Observability

All services expose `/metrics` endpoints for Prometheus monitoring. The system maintains full traceability through `t_run_trace` and `t_run_audit` tables, enabling end-to-end workflow monitoring and debugging.

## AI Integration

The AI layer uses Qwen/DeepSeek models via Ollama for stock recommendation analysis. All AI outputs are stored as JSONB in the database with proper context and explanations for auditability.