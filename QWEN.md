# LJWX Stock AI v2.0 - QWEN Context File

## Project Overview

LJWX Stock AI v2.0 is an enterprise-level AI stock recommendation and backtesting platform that implements a fully automated closed-loop of data collection → AI recommendation → backtesting → reporting → monitoring. The project uses microservices architecture orchestrated by LangGraph with PostgreSQL/TimescaleDB as the primary data store.

## Architecture

The system follows a microservices architecture orchestrated by LangGraph with the following core services:

- **data_collector** (port 45001): Fetches market data from Tushare and financial announcements
- **ai_recommender** (port 45002): Uses Qwen/DeepSeek models via Ollama for stock recommendations
- **backtest_engine** (port 45003): Backtrader-based backtesting module
- **report_service** (port 45004): Generates Markdown + PDF reports
- **dashboard_api**: Provides aggregated metrics for Grafana
- **gateway**: Unified REST API entry point

The LangGraph workflow follows: `fetch → recommend → backtest → report → audit`

## Project Structure

```
ljwx-stock-ai/
├── apps/                      # Microservice applications
│   ├── ai_recommender/       # AI recommendation service
│   ├── backtest_engine/      # Backtesting engine
│   ├── data_collector/       # Data collection service
│   ├── dashboard_api/        # Dashboard API service
│   ├── gateway/              # API gateway
│   └── report_service/       # Report generation service
├── db/                       # Database schema and migrations
│   ├── init_sql/             # SQL initialization scripts
│   ├── migrations/           # Database migration files
│   ├── performance/          # Performance optimization scripts
│   └── seed_data/            # Initial seed data
├── infra/                    # Infrastructure configuration
│   └── docker-compose.yml    # Docker Compose configuration
├── orchestration/            # LangGraph orchestration files
│   └── langgraph/            # LangGraph project configurations
├── observability/            # Monitoring and observability config
│   ├── prometheus/           # Prometheus configuration
│   └── grafana/              # Grafana dashboard configurations
├── tests/                    # Test files
├── .env                      # Environment variables
├── CLAUDE.md                 # Claude Code guidance
├── Makefile                  # Make commands
├── README.md                 # Project README
└── pytest.ini                # Pytest configuration
```

## Database Schema

The application uses PostgreSQL with TimescaleDB extension for time-series data. Key tables include:

- `t_stock_daily`: Partitioned table for daily stock data
- `t_stock_minute`: TimescaleDB hypertable for minute-level data
- `t_ai_recommend`: AI-generated stock recommendations
- `t_backtest_result`: Backtesting results and performance metrics
- `t_run_trace`: Execution trace for workflow monitoring
- `t_run_audit`: Audit logs for workflow runs
- `t_company_announcement`: Company announcements and financial news
- `t_financial_report`: Financial statements and reports
- `t_financial_indicators`: Calculated financial indicators

## Technology Stack

- **Backend**: Python (microservices)
- **Database**: PostgreSQL + TimescaleDB (for time-series data)
- **Orchestration**: LangGraph
- **AI/ML**: Qwen/DeepSeek models via Ollama
- **Data Sources**: Tushare API
- **Monitoring**: Prometheus + Grafana
- **Containerization**: Docker + Docker Compose
- **Message Queue**: (Implied by architecture)

## Environment Variables

Key environment variables in `.env`:
- `TUSHARE_TOKEN`: Tushare API token for market data
- `POSTGRES_USER`: Database user (default: stock)
- `POSTGRES_PASSWORD`: Database password (default: stock123)
- `POSTGRES_DB`: Database name (default: stock_ai)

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

## Service Ports

- PostgreSQL: 5432
- data_collector: 45001
- ai_recommender: 45002
- backtest_engine: 45003
- report_service: 45004
- LangGraph Studio: 48080 (external) → 8080 (container)
- Prometheus: 49090 (external) → 9090 (container)
- Grafana: 43000 (external) → 3000 (container)

## AI Integration

The AI layer uses Qwen/DeepSeek models via Ollama for stock recommendation analysis. All AI outputs are stored as JSONB in the database with proper context and explanations for auditability.

## Monitoring & Observability

All services expose `/metrics` endpoints for Prometheus monitoring. The system maintains full traceability through `t_run_trace` and `t_run_audit` tables, enabling end-to-end workflow monitoring and debugging.

## Data Model

Core database tables include:
- `t_stock_daily`: Symbol, trade_date, OHLCV data, source
- `t_company_announcement`: Company announcements and summaries
- `t_ai_recommend`: AI recommendations with JSONB data
- `t_backtest_result`: Backtest metrics and curves (JSONB)
- `t_run_trace` / `t_run_audit`: Full workflow tracing and auditing

## Development Guidelines

1. **Database Migrations**: Use the db/migrations directory for schema changes
2. **Service Development**: Each service in the apps/ directory should be developed independently
3. **Testing**: Write comprehensive tests following pytest conventions
4. **Monitoring**: All services should expose Prometheus metrics
5. **Configuration**: Use environment variables for configuration
6. **Logging**: Implement structured logging for debugging and monitoring
7. **Documentation**: Keep documentation updated in the docs/ directory

## Common Tasks

- **Update stock data**: Use data_collector service to fetch latest market data
- **Run backtests**: Trigger backtest_engine with specific parameters
- **Generate AI recommendations**: Call ai_recommender service with input data
- **Monitor system**: Check Grafana dashboards and Prometheus metrics
- **Audit workflows**: Review t_run_audit and t_run_trace tables for workflow analysis