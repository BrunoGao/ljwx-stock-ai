# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

LJWX Stock AI v2.0 is an enterprise-level AI stock recommendation and backtesting platform template designed for AI-assisted development.

**⚠️ IMPORTANT: This is a project template/framework, not a working implementation**
- All service directories are empty and require implementation
- Extensive documentation and infrastructure configuration is provided
- Designed for systematic AI-assisted development using the provided AI bluebook

The system implements a fully automated closed-loop of: data collection → AI recommendation → backtesting → reporting → monitoring.

## Architecture

The system follows a microservices architecture orchestrated by LangGraph with the following core services:

- **data_collector** (port 45001): Fetches market data from Tushare and financial announcements
- **ai_recommender** (port 45002): Uses Qwen/DeepSeek models via Ollama for stock recommendations
- **backtest_engine** (port 45003): Backtrader-based backtesting module
- **report_service** (port 45004): Generates Markdown + PDF reports
- **dashboard_api**: Provides aggregated metrics for Grafana
- **gateway**: Unified REST API entry point

The LangGraph workflow follows: `fetch → recommend → backtest → report → audit`

## Getting Started

### Initial Project Setup
```bash
# Initialize project structure and basic configuration
./init_project.sh

# Initialize AI bluebook documentation (contains development prompts)
./init_ai_bluebook.sh
```

### Infrastructure
```bash
# Start all services with Docker Compose (note: services don't exist yet)
docker compose -f infra/docker-compose.yml up -d

# Stop all services
docker compose -f infra/docker-compose.yml down
```

### Development Status
- ✅ Architecture documentation and flow configurations
- ✅ Database schema and migrations in `db/`
- ✅ Docker Compose infrastructure setup in `infra/`
- ✅ Monitoring and observability configuration in `observability/`
- ✅ AI development bluebook with implementation prompts in `docs/ai-bluebook/`
- ❌ Python service implementations (all `apps/` directories are empty)
- ❌ Service dependencies and requirements files
- ❌ Test implementations (all test files are empty)
- ❌ Dockerfiles for individual services

## Development Workflow

### AI-Assisted Development Approach
This project is designed for systematic AI-assisted development:

1. **Use the AI Bluebook**: The `docs/ai-bluebook/` directory contains structured prompts and task definitions
2. **Follow Service Tasks**: Each service has a corresponding task file in `docs/ai-bluebook/04_SERVICE_TASKS/`
3. **Implementation Prompts**: Use prompts in `docs/ai-bluebook/05_PROMPTS/` for code generation

### Implementation Steps
1. Run `./init_project.sh` and `./init_ai_bluebook.sh`
2. Implement services in order: data_collector → ai_recommender → backtest_engine → report_service
3. Each service needs:
   - Python FastAPI application in `apps/{service_name}/`
   - `requirements.txt` for dependencies
   - `Dockerfile` for containerization
   - Tests in `tests/`
   - Prometheus metrics endpoint

### Testing
```bash
# Run all tests (currently empty - needs implementation)
pytest

# Run specific test file (currently empty - needs implementation)
pytest tests/test_services.py

# Run performance tests (currently empty - needs implementation)
pytest tests/test_perf.py
```

## Key Design Principles

- **Modular**: Each service is independently built and tested
- **Observable**: All nodes record run_id and metrics
- **Reproducible**: Data/parameter/code version consistency
- **Explainable**: AI outputs include contextual explanations
- **AI-Assisted**: Designed for systematic development using AI prompts

## Data Model

Core database tables (PostgreSQL + TimescaleDB):
- `t_stock_daily`: Symbol, trade_date, OHLCV data, source
- `t_company_announcement`: Company announcements and summaries
- `t_ai_recommend`: AI recommendations with JSONB data
- `t_backtest_result`: Backtest metrics and curves (JSONB)
- `t_run_trace` / `t_run_audit`: Full workflow tracing and auditing

## Configuration

### Environment Variables
The `.env` file is created by `./init_project.sh` with:
- `TUSHARE_TOKEN`: Tushare API token for market data (needs to be set)
- `POSTGRES_USER`: Database user (default: stock)
- `POSTGRES_PASSWORD`: Database password (default: stock123)
- `POSTGRES_DB`: Database name (default: stock_ai)

### Service Configuration
Each service should read configuration from environment variables and expose:
- `/health` endpoint for health checks
- `/metrics` endpoint for Prometheus monitoring
- FastAPI automatic docs at `/docs`

## Service Ports

### Internal Services (Docker Compose)
- PostgreSQL: 5432
- data_collector: 5001 (internal) → 45001 (external in docker-compose)
- ai_recommender: 5002 (internal) → 45002 (external)
- backtest_engine: 5003 (internal) → 45003 (external)
- report_service: 5004 (internal) → 45004 (external)
- LangGraph: 8080
- Prometheus: 9090 → 49090 (external)
- Grafana: 3000 → 43000 (external)

### External Access Ports
- LangGraph Studio: 48080 (external) → 8080 (container)
- Prometheus: 49090 (external) → 9090 (container)
- Grafana: 43000 (external) → 3000 (container)

## Monitoring & Observability

All services expose `/metrics` endpoints for Prometheus monitoring. The system maintains full traceability through `t_run_trace` and `t_run_audit` tables, enabling end-to-end workflow monitoring and debugging.

### Monitoring Stack
- **Prometheus**: Metrics collection at `http://localhost:49090`
- **Grafana**: Visualization dashboards at `http://localhost:43000`
- **LangGraph Studio**: Workflow monitoring at `http://localhost:48080`

## AI Integration

The AI layer uses Qwen/DeepSeek models via Ollama for stock recommendation analysis. All AI outputs are stored as JSONB in the database with proper context and explanations for auditability.

### AI Development Resources
- Implementation prompts in `docs/ai-bluebook/05_PROMPTS/`
- Service task specifications in `docs/ai-bluebook/04_SERVICE_TASKS/`
- Architecture specifications in `docs/ai-bluebook/01_ARCHITECTURE_SPEC.md`

## Important Notes

- This project requires manual implementation of all services
- Database schema is ready in `db/01_init_database.sql`
- Infrastructure configuration is complete in `infra/docker-compose.yml`
- Use the AI bluebook for systematic development approach
- Each service needs independent requirements.txt and Dockerfile