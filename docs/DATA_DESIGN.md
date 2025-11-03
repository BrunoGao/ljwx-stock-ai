# LJWX Stock AI 2.0 - 数据设计规范

## 数据层架构概述

### 设计原则
- **分层存储**：热数据（PostgreSQL）+ 冷数据（Parquet）+ 对象存储（MinIO）
- **多源融合**：行情 + 财务 + 公告 + 板块 + 舆情 + 宏观数据
- **版本控制**：数据快照与参数版本化
- **时序优化**：TimescaleDB 高效查询历史数据
- **可追溯性**：RunID 贯穿全流程数据血缘

### 数据源分类

| 层级 | 数据源 | 说明 | 更新频率 | 存储方式 |
|------|--------|------|----------|----------|
| 行情层 | Tushare（日线/分钟） | OHLCV 数据，复权因子 | 实时/每日 | PostgreSQL + Timescale |
| 财务层 | Tushare + 东方财富 | 财报、财务指标、分红 | 季度 | PostgreSQL + Parquet |
| 公告层 | 巨潮资讯/同花顺爬虫 | 公司公告，重大事件 | 实时 | PostgreSQL + JSONB |
| 板块层 | 同花顺/东方财富 | 行业分类，概念板块 | 每日 | PostgreSQL |
| 舆情层 | 新浪/雪球 | 新闻情感，市场情绪 | 实时 | PostgreSQL + 向量数据库 |
| 宏观层 | Tushare 宏观接口 | 经济指标，政策数据 | 月度 | PostgreSQL |

## 核心数据模型

### 1. 行情数据表

#### t_stock_daily - 日线行情
```sql
CREATE TABLE t_stock_daily (
    symbol VARCHAR(20) NOT NULL,
    trade_date DATE NOT NULL,
    open DECIMAL(10,3),
    high DECIMAL(10,3),
    low DECIMAL(10,3),
    close DECIMAL(10,3),
    volume BIGINT,
    amount DECIMAL(15,2),
    adj_factor DECIMAL(10,6),
    turnover_rate DECIMAL(8,4),
    pe_ratio DECIMAL(8,2),
    pb_ratio DECIMAL(8,2),
    source VARCHAR(20) DEFAULT 'tushare',
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now(),
    PRIMARY KEY (symbol, trade_date)
) PARTITION BY RANGE (trade_date);

-- 按月分区
CREATE TABLE t_stock_daily_2024_01 PARTITION OF t_stock_daily
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');

-- 索引
CREATE INDEX idx_stock_daily_symbol_date ON t_stock_daily (symbol, trade_date DESC);
CREATE INDEX idx_stock_daily_trade_date ON t_stock_daily (trade_date);
```

#### t_stock_minute - 分钟线行情（TimescaleDB）
```sql
-- 创建 TimescaleDB 扩展
CREATE EXTENSION IF NOT EXISTS timescaledb;

CREATE TABLE t_stock_minute (
    time TIMESTAMPTZ NOT NULL,
    symbol VARCHAR(20) NOT NULL,
    open DECIMAL(10,3),
    high DECIMAL(10,3),
    low DECIMAL(10,3),
    close DECIMAL(10,3),
    volume BIGINT,
    amount DECIMAL(15,2),
    source VARCHAR(20) DEFAULT 'tushare'
);

-- 转换为 hypertable
SELECT create_hypertable('t_stock_minute', 'time', 'symbol', 16);

-- 索引
CREATE INDEX idx_stock_minute_symbol_time ON t_stock_minute (symbol, time DESC);
```

### 2. 财务数据表

#### t_financial_report - 财务报表
```sql
CREATE TABLE t_financial_report (
    id BIGSERIAL PRIMARY KEY,
    symbol VARCHAR(20) NOT NULL,
    report_date DATE NOT NULL,
    report_type VARCHAR(20) NOT NULL, -- 'Q1', 'Q2', 'Q3', 'Q4', 'A'
    revenue DECIMAL(15,2),
    net_profit DECIMAL(15,2),
    total_assets DECIMAL(15,2),
    total_liabilities DECIMAL(15,2),
    operating_cash_flow DECIMAL(15,2),
    eps DECIMAL(8,2),
    roe DECIMAL(8,4),
    roa DECIMAL(8,4),
    debt_ratio DECIMAL(8,4),
    current_ratio DECIMAL(8,4),
    source VARCHAR(20) DEFAULT 'tushare',
    created_at TIMESTAMP DEFAULT now(),
    UNIQUE(symbol, report_date, report_type)
);

CREATE INDEX idx_financial_report_symbol_date ON t_financial_report (symbol, report_date DESC);
```

#### t_financial_indicator - 财务指标
```sql
CREATE TABLE t_financial_indicator (
    id BIGSERIAL PRIMARY KEY,
    symbol VARCHAR(20) NOT NULL,
    trade_date DATE NOT NULL,
    pe DECIMAL(8,2),
    pb DECIMAL(8,2),
    ps DECIMAL(8,2),
    pcf DECIMAL(8,2),
    market_cap DECIMAL(15,2),
    circulating_cap DECIMAL(15,2),
    source VARCHAR(20) DEFAULT 'tushare',
    created_at TIMESTAMP DEFAULT now(),
    UNIQUE(symbol, trade_date)
);
```

### 3. 公告与事件数据

#### t_company_announcement - 公司公告
```sql
CREATE TABLE t_company_announcement (
    id BIGSERIAL PRIMARY KEY,
    symbol VARCHAR(20) NOT NULL,
    title VARCHAR(500) NOT NULL,
    content TEXT,
    pub_date TIMESTAMP NOT NULL,
    announcement_type VARCHAR(50),
    importance_level INTEGER DEFAULT 1, -- 1-5 重要程度
    url VARCHAR(500),
    summary TEXT,
    sentiment_score DECIMAL(4,3), -- -1 到 1
    keywords TEXT[],
    source VARCHAR(20) DEFAULT 'cninfo',
    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_announcement_symbol_date ON t_company_announcement (symbol, pub_date DESC);
CREATE INDEX idx_announcement_type ON t_company_announcement (announcement_type);
CREATE INDEX idx_announcement_sentiment ON t_company_announcement (sentiment_score) WHERE sentiment_score IS NOT NULL;
```

#### t_news_sentiment - 新闻舆情
```sql
CREATE TABLE t_news_sentiment (
    id BIGSERIAL PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    content TEXT,
    symbols VARCHAR(20)[], -- 相关股票代码
    pub_time TIMESTAMP NOT NULL,
    source VARCHAR(50),
    sentiment DECIMAL(4,3), -- -1 到 1
    confidence DECIMAL(4,3), -- 0 到 1
    keywords TEXT[],
    embedding VECTOR(768), -- 文本向量，用于相似度搜索
    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_news_sentiment_symbols ON t_news_sentiment USING GIN(symbols);
CREATE INDEX idx_news_sentiment_time ON t_news_sentiment (pub_time DESC);
CREATE INDEX idx_news_sentiment_embedding ON t_news_sentiment USING ivfflat (embedding vector_cosine_ops);
```

### 4. 板块与行业数据

#### t_sector_info - 板块信息
```sql
CREATE TABLE t_sector_info (
    id BIGSERIAL PRIMARY KEY,
    sector_code VARCHAR(20) UNIQUE NOT NULL,
    sector_name VARCHAR(100) NOT NULL,
    sector_type VARCHAR(20) NOT NULL, -- 'industry', 'concept', 'region'
    parent_code VARCHAR(20),
    description TEXT,
    source VARCHAR(20) DEFAULT 'eastmoney',
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now()
);

CREATE TABLE t_sector_members (
    symbol VARCHAR(20) NOT NULL,
    sector_code VARCHAR(20) NOT NULL,
    weight DECIMAL(8,4) DEFAULT 1.0,
    in_date DATE NOT NULL,
    out_date DATE,
    created_at TIMESTAMP DEFAULT now(),
    PRIMARY KEY (symbol, sector_code, in_date),
    FOREIGN KEY (sector_code) REFERENCES t_sector_info(sector_code)
);

CREATE INDEX idx_sector_members_symbol ON t_sector_members (symbol);
CREATE INDEX idx_sector_members_sector ON t_sector_members (sector_code);
```

### 5. AI 推荐与回测结果

#### t_ai_recommend - AI 推荐结果
```sql
CREATE TABLE t_ai_recommend (
    id BIGSERIAL PRIMARY KEY,
    run_id VARCHAR(50) NOT NULL,
    symbol VARCHAR(20) NOT NULL,
    recommend_date DATE NOT NULL,
    recommend_type VARCHAR(20) DEFAULT 'stock',
    weight DECIMAL(8,4) NOT NULL, -- 推荐权重
    score DECIMAL(8,4), -- AI 评分
    confidence DECIMAL(4,3), -- 置信度
    reason TEXT, -- 推荐理由
    features JSONB, -- 特征数据
    model_name VARCHAR(50),
    model_version VARCHAR(20),
    metadata JSONB, -- 其他元数据
    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_ai_recommend_run_id ON t_ai_recommend (run_id);
CREATE INDEX idx_ai_recommend_symbol_date ON t_ai_recommend (symbol, recommend_date DESC);
CREATE INDEX idx_ai_recommend_features ON t_ai_recommend USING GIN(features);
```

#### t_backtest_result - 回测结果
```sql
CREATE TABLE t_backtest_result (
    id BIGSERIAL PRIMARY KEY,
    run_id VARCHAR(50) NOT NULL,
    strategy_name VARCHAR(100),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    initial_capital DECIMAL(15,2) DEFAULT 1000000,
    final_capital DECIMAL(15,2),
    total_return DECIMAL(8,4),
    annualized_return DECIMAL(8,4),
    max_drawdown DECIMAL(8,4),
    sharpe_ratio DECIMAL(8,4),
    sortino_ratio DECIMAL(8,4),
    win_rate DECIMAL(8,4),
    profit_loss_ratio DECIMAL(8,4),
    volatility DECIMAL(8,4),
    beta DECIMAL(8,4),
    alpha DECIMAL(8,4),
    metrics JSONB, -- 其他指标
    curve JSONB, -- 收益曲线数据点
    positions JSONB, -- 持仓历史
    trades JSONB, -- 交易记录
    benchmark VARCHAR(20) DEFAULT '000300.SH', -- 基准指数
    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_backtest_result_run_id ON t_backtest_result (run_id);
CREATE INDEX idx_backtest_result_dates ON t_backtest_result (start_date, end_date);
CREATE INDEX idx_backtest_result_metrics ON t_backtest_result USING GIN(metrics);
```

### 6. 流程追踪与审计

#### t_run_trace - 流程执行追踪
```sql
CREATE TABLE t_run_trace (
    id BIGSERIAL PRIMARY KEY,
    run_id VARCHAR(50) NOT NULL,
    node_id VARCHAR(50) NOT NULL,
    node_type VARCHAR(30) NOT NULL, -- 'http', 'python', 'llm'
    start_time TIMESTAMP NOT NULL,
    end_time TIMESTAMP,
    duration DECIMAL(10,3), -- 执行时长（秒）
    status VARCHAR(20) NOT NULL, -- 'running', 'success', 'failed', 'skipped'
    input_data JSONB,
    output_data JSONB,
    error_message TEXT,
    metrics JSONB, -- 节点级指标
    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_run_trace_run_id ON t_run_trace (run_id);
CREATE INDEX idx_run_trace_node_time ON t_run_trace (node_id, start_time DESC);
CREATE INDEX idx_run_trace_status ON t_run_trace (status);
```

#### t_run_audit - 运行审计
```sql
CREATE TABLE t_run_audit (
    id BIGSERIAL PRIMARY KEY,
    run_id VARCHAR(50) UNIQUE NOT NULL,
    flow_name VARCHAR(100) NOT NULL,
    project_name VARCHAR(50) DEFAULT 'stock_ai',
    trigger_type VARCHAR(20) DEFAULT 'manual', -- 'manual', 'schedule', 'api'
    trigger_by VARCHAR(50),
    params JSONB NOT NULL, -- 输入参数
    status VARCHAR(20) NOT NULL, -- 'running', 'success', 'failed'
    start_time TIMESTAMP NOT NULL,
    end_time TIMESTAMP,
    total_duration DECIMAL(10,3),
    node_count INTEGER DEFAULT 0,
    success_count INTEGER DEFAULT 0,
    failed_count INTEGER DEFAULT 0,
    model_name VARCHAR(50),
    model_version VARCHAR(20),
    code_hash VARCHAR(40), -- git commit hash
    data_snapshot_uri TEXT, -- 数据快照路径
    report_uri TEXT, -- 报告文件路径
    final_metrics JSONB, -- 最终指标汇总
    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_run_audit_run_id ON t_run_audit (run_id);
CREATE INDEX idx_run_audit_flow_time ON t_run_audit (flow_name, start_time DESC);
CREATE INDEX idx_run_audit_status ON t_run_audit (status);
```

## 数据质量与治理

### 数据校验规则
```sql
-- 行情数据校验
ALTER TABLE t_stock_daily ADD CONSTRAINT chk_daily_price_logic
CHECK (high >= low AND high >= open AND high >= close AND
       low <= open AND low <= close AND volume >= 0 AND amount >= 0);

-- 财务数据校验
ALTER TABLE t_financial_report ADD CONSTRAINT chk_financial_positive
CHECK (revenue >= 0 AND total_assets >= 0);

-- 权重校验
ALTER TABLE t_ai_recommend ADD CONSTRAINT chk_weight_range
CHECK (weight >= 0 AND weight <= 1);
```

### 数据更新策略
```sql
-- 创建更新时间触发器
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_stock_daily_updated_at
    BEFORE UPDATE ON t_stock_daily
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

## 数据生命周期管理

### 数据分区策略
- **日线数据**：按月分区，保留 10 年
- **分钟数据**：按日分区，保留 2 年
- **财务数据**：按季度分区，永久保留
- **公告数据**：按月分区，保留 5 年
- **回测结果**：按月分区，保留 3 年

### 数据归档策略
```sql
-- 创建归档表
CREATE TABLE t_stock_daily_archive (LIKE t_stock_daily INCLUDING ALL);

-- 归档 3 年前的数据
INSERT INTO t_stock_daily_archive
SELECT * FROM t_stock_daily
WHERE trade_date < current_date - interval '3 years';

-- 删除原表中的旧数据
DELETE FROM t_stock_daily
WHERE trade_date < current_date - interval '3 years';
```

## 数据访问模式

### 常用查询模式
```sql
-- 获取股票最新行情
SELECT * FROM t_stock_daily
WHERE symbol = '600519.SZ'
ORDER BY trade_date DESC
LIMIT 1;

-- 计算技术指标
SELECT
    symbol,
    trade_date,
    close,
    LAG(close, 1) OVER (PARTITION BY symbol ORDER BY trade_date) as prev_close,
    (close - LAG(close, 1) OVER (PARTITION BY symbol ORDER BY trade_date)) /
    LAG(close, 1) OVER (PARTITION BY symbol ORDER BY trade_date) as daily_return
FROM t_stock_daily
WHERE symbol = '600519.SZ'
AND trade_date >= '2024-01-01'
ORDER BY trade_date;

-- AI 推荐汇总
SELECT
    run_id,
    COUNT(*) as recommend_count,
    SUM(weight) as total_weight,
    AVG(score) as avg_score,
    AVG(confidence) as avg_confidence
FROM t_ai_recommend
GROUP BY run_id
ORDER BY run_id DESC;
```

### 性能优化
- 合理使用分区裁剪
- 时间范围查询使用索引
- JSONB 字段创建 GIN 索引
- 定期执行 VACUUM 和 ANALYZE
- 使用连接池管理数据库连接

## 数据安全与备份

### 备份策略
- **全量备份**：每周一次全库备份
- **增量备份**：每日增量备份
- **实时同步**：关键表实时同步到备份库
- **异地备份**：定期备份到云存储

### 权限管理
```sql
-- 创建只读用户
CREATE USER stock_readonly WITH PASSWORD 'readonly_pass';
GRANT SELECT ON ALL TABLES IN SCHEMA public TO stock_readonly;

-- 创建应用用户
CREATE USER stock_app WITH PASSWORD 'app_pass';
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA public TO stock_app;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO stock_app;
```