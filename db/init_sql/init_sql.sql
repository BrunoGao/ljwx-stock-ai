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
