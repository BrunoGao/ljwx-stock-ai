-- ========================================
-- LJWX Stock AI 2.0 - 核心数据表创建脚本
-- 创建时间: 2025-11-03
-- 版本: v2.0.0
-- 描述: 创建所有核心业务表
-- ========================================

\c stock_ai;

-- ========================================
-- 1. 股票基础信息表
-- ========================================

CREATE TABLE stock_data.t_stock_info (
    id BIGSERIAL PRIMARY KEY,
    symbol VARCHAR(20) UNIQUE NOT NULL,
    name VARCHAR(200) NOT NULL,
    market stock_data.market_type NOT NULL,
    stock_type stock_data.stock_type DEFAULT 'STOCK',
    industry VARCHAR(100),
    sector VARCHAR(100),
    list_date DATE,
    delist_date DATE,
    is_active BOOLEAN DEFAULT TRUE,
    total_shares BIGINT,
    circulating_shares BIGINT,
    market_cap DECIMAL(20,2),
    pe_ratio DECIMAL(10,2),
    pb_ratio DECIMAL(10,2),
    description TEXT,
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_stock_info_symbol ON stock_data.t_stock_info (symbol);
CREATE INDEX idx_stock_info_market_active ON stock_data.t_stock_info (market, is_active);
CREATE INDEX idx_stock_info_industry ON stock_data.t_stock_info (industry) WHERE industry IS NOT NULL;

-- ========================================
-- 2. 交易日历表
-- ========================================

CREATE TABLE stock_data.t_trading_calendar (
    id BIGSERIAL PRIMARY KEY,
    trade_date DATE UNIQUE NOT NULL,
    is_trading_day BOOLEAN NOT NULL DEFAULT TRUE,
    market stock_data.market_type NOT NULL,
    holiday_name VARCHAR(100),
    is_half_day BOOLEAN DEFAULT FALSE,
    trading_session JSONB, -- 交易时段信息
    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_trading_calendar_date ON stock_data.t_trading_calendar (trade_date);
CREATE INDEX idx_trading_calendar_market_trading ON stock_data.t_trading_calendar (market, is_trading_day);

-- ========================================
-- 3. 股票日线行情表（分区表）
-- ========================================

CREATE TABLE stock_data.t_stock_daily (
    symbol VARCHAR(20) NOT NULL,
    trade_date DATE NOT NULL,
    open stock_data.price_value,
    high stock_data.price_value,
    low stock_data.price_value,
    close stock_data.price_value,
    adj_close stock_data.price_value,
    volume stock_data.volume_value,
    amount DECIMAL(20,2),
    turnover_rate stock_data.ratio_value,
    pe_ratio stock_data.ratio_value,
    pb_ratio stock_data.ratio_value,
    ps_ratio stock_data.ratio_value,
    pcf_ratio stock_data.ratio_value,
    market_cap DECIMAL(20,2),
    circulating_market_cap DECIMAL(20,2),
    data_source stock_data.data_source DEFAULT 'TUSHARE',
    is_suspended BOOLEAN DEFAULT FALSE,
    data_quality_score DECIMAL(5,2) CHECK (data_quality_score >= 0 AND data_quality_score <= 100),
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now(),
    PRIMARY KEY (symbol, trade_date),
    CONSTRAINT chk_stock_daily_price_logic
        CHECK (stock_data.validate_price_data(open, high, low, close)),
    CONSTRAINT chk_stock_daily_volume_positive
        CHECK (volume >= 0),
    CONSTRAINT chk_stock_daily_amount_positive
        CHECK (amount >= 0)
) PARTITION BY RANGE (trade_date);

-- 创建分区（自动创建未来12个月的分区）
DO $$
DECLARE
    i INTEGER;
    partition_name TEXT;
    start_date DATE;
    end_date DATE;
BEGIN
    FOR i IN 0..11 LOOP
        start_date := date_trunc('month', CURRENT_DATE + (i || ' months')::INTERVAL);
        end_date := start_date + INTERVAL '1 month';
        partition_name := 't_stock_daily_' || to_char(start_date, 'YYYY_MM');

        EXECUTE format('CREATE TABLE IF NOT EXISTS stock_data.%I PARTITION OF stock_data.t_stock_daily
                        FOR VALUES FROM (%L) TO (%L)',
                       partition_name, start_date, end_date);
    END LOOP;
END $$;

-- 为分区表创建索引
DO $$
DECLARE
    partition_name TEXT;
BEGIN
    FOR i IN 0..11 LOOP
        partition_name := 't_stock_daily_' || to_char(date_trunc('month', CURRENT_DATE + (i || 'months')::INTERVAL), 'YYYY_MM');
        EXECUTE format('CREATE INDEX IF NOT EXISTS %I ON stock_data.%I (symbol, trade_date DESC)',
                       'idx_' || partition_name || '_symbol_date', partition_name);
    END LOOP;
END $$;

-- ========================================
-- 4. 股票分钟线行情表（TimescaleDB Hypertable）
-- ========================================

CREATE TABLE stock_data.t_stock_minute (
    time TIMESTAMPTZ NOT NULL,
    symbol VARCHAR(20) NOT NULL,
    open stock_data.price_value,
    high stock_data.price_value,
    low stock_data.price_value,
    close stock_data.price_value,
    volume stock_data.volume_value,
    amount DECIMAL(20,2),
    data_source stock_data.data_source DEFAULT 'TUSHARE',
    created_at TIMESTAMP DEFAULT now(),
    PRIMARY KEY (symbol, time),
    CONSTRAINT chk_minute_price_logic
        CHECK (stock_data.validate_price_data(open, high, low, close))
);

-- 如果安装了TimescaleDB，转换为hypertable
-- DO $$
-- BEGIN
--     IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'timescaledb') THEN
--         PERFORM create_hypertable('stock_data.t_stock_minute', 'time', 'symbol', 16);
--         PERFORM add_retention_policy('stock_data.t_stock_minute', INTERVAL '30 days');
--     END IF;
-- END $$;

CREATE INDEX idx_stock_minute_symbol_time ON stock_data.t_stock_minute (symbol, time DESC);
CREATE INDEX idx_stock_minute_time ON stock_data.t_stock_minute (time DESC);

-- ========================================
-- 5. 财务报表数据表
-- ========================================

CREATE TABLE stock_data.t_financial_report (
    id BIGSERIAL PRIMARY KEY,
    symbol VARCHAR(20) NOT NULL,
    report_date DATE NOT NULL,
    report_type VARCHAR(20) NOT NULL, -- 'Q1', 'Q2', 'Q3', 'Q4', 'A' (年报)
    report_period VARCHAR(20) NOT NULL, -- 报告期 '2024Q1', '2024A'

    -- 利润表数据
    total_revenue DECIMAL(20,2),
    operating_revenue DECIMAL(20,2),
    net_profit DECIMAL(20,2),
    operating_profit DECIMAL(20,2),
    total_profit DECIMAL(20,2),
    gross_profit DECIMAL(20,2),

    -- 资产负债表数据
    total_assets DECIMAL(20,2),
    current_assets DECIMAL(20,2),
    total_liabilities DECIMAL(20,2),
    current_liabilities DECIMAL(20,2),
    shareholders_equity DECIMAL(20,2),

    -- 现金流量表数据
    operating_cash_flow DECIMAL(20,2),
    investing_cash_flow DECIMAL(20,2),
    financing_cash_flow DECIMAL(20,2),
    net_cash_flow DECIMAL(20,2),

    -- 关键指标
    earnings_per_share DECIMAL(10,4),
    diluted_eps DECIMAL(10,4),
    roe DECIMAL(8,4), -- 净资产收益率
    roa DECIMAL(8,4), -- 总资产收益率
    roic DECIMAL(8,4), -- 投入资本回报率
    debt_ratio DECIMAL(8,4), -- 资产负债率
    current_ratio DECIMAL(8,4), -- 流动比率
    quick_ratio DECIMAL(8,4), -- 速动比率

    -- 元数据
    currency VARCHAR(10) DEFAULT 'CNY',
    audit_firm VARCHAR(200),
    audit_opinion VARCHAR(50), -- 审计意见
    data_source stock_data.data_source DEFAULT 'TUSHARE',
    publish_date DATE,
    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now(),

    CONSTRAINT uk_financial_report UNIQUE (symbol, report_date, report_type),
    CONSTRAINT chk_financial_report_positive
        CHECK (total_revenue >= 0 AND total_assets >= 0),
    CONSTRAINT chk_financial_report_ratios
        CHECK (roe BETWEEN -10 AND 10 AND roa BETWEEN -10 AND 10)
);

CREATE INDEX idx_financial_report_symbol_date ON stock_data.t_financial_report (symbol, report_date DESC);
CREATE INDEX idx_financial_report_type_date ON stock_data.t_financial_report (report_type, report_date DESC);
CREATE INDEX idx_financial_report_period ON stock_data.t_financial_report (report_period);

-- ========================================
-- 6. 财务指标表
-- ========================================

CREATE TABLE stock_data.t_financial_indicators (
    id BIGSERIAL PRIMARY KEY,
    symbol VARCHAR(20) NOT NULL,
    trade_date DATE NOT NULL,

    -- 估值指标
    pe DECIMAL(10,2),
    pe_ttm DECIMAL(10,2), -- 滚动市盈率
    pb DECIMAL(10,2),
    ps DECIMAL(10,2),
    ps_ttm DECIMAL(10,2),
    pcf DECIMAL(10,2),
    pcf_ttm DECIMAL(10,2),

    -- 市值指标
    total_market_cap DECIMAL(20,2),
    circulating_market_cap DECIMAL(20,2),

    -- 盈利能力指标
    roe DECIMAL(8,4),
    roa DECIMAL(8,4),
    roic DECIMAL(8,4),
    gross_profit_margin DECIMAL(8,4),
    net_profit_margin DECIMAL(8,4),

    -- 偿债能力指标
    debt_to_asset DECIMAL(8,4),
    debt_to_equity DECIMAL(8,4),
    current_ratio DECIMAL(8,4),
    quick_ratio DECIMAL(8,4),

    -- 营运能力指标
    inventory_turnover DECIMAL(8,4),
    accounts_receivable_turnover DECIMAL(8,4),
    total_asset_turnover DECIMAL(8,4),

    -- 成长性指标
    revenue_growth_rate DECIMAL(8,4),
    net_profit_growth_rate DECIMAL(8,4),
    eps_growth_rate DECIMAL(8,4),

    -- 股息指标
    dividend_yield DECIMAL(8,4),
    dividend_payout_ratio DECIMAL(8,4),

    data_source stock_data.data_source DEFAULT 'TUSHARE',
    created_at TIMESTAMP DEFAULT now(),

    CONSTRAINT uk_financial_indicators UNIQUE (symbol, trade_date)
);

CREATE INDEX idx_financial_indicators_symbol_date ON stock_data.t_financial_indicators (symbol, trade_date DESC);
CREATE INDEX idx_financial_indicators_pe ON stock_data.t_financial_indicators (pe) WHERE pe IS NOT NULL;
CREATE INDEX idx_financial_indicators_roe ON stock_data.t_financial_indicators (roe) WHERE roe IS NOT NULL;

-- ========================================
-- 7. 公司公告表
-- ========================================

CREATE TABLE stock_data.t_company_announcement (
    id BIGSERIAL PRIMARY KEY,
    symbol VARCHAR(20) NOT NULL,
    title VARCHAR(500) NOT NULL,
    content TEXT,
    pub_date TIMESTAMP NOT NULL,
    announcement_type stock_data.announcement_type,
    importance_level INTEGER DEFAULT 1 CHECK (importance_level BETWEEN 1 AND 5),
    url VARCHAR(1000),
    summary TEXT,

    -- 情感分析结果
    sentiment_score DECIMAL(4,3) CHECK (sentiment_score BETWEEN -1 AND 1),
    sentiment_confidence DECIMAL(4,3) CHECK (sentiment_confidence BETWEEN 0 AND 1),

    -- 关键词提取
    keywords TEXT[],
    entities JSONB, -- 命名实体识别结果

    -- 影响分析
    price_impact_prediction DECIMAL(8,4), -- 预测价格影响
    volume_impact_prediction DECIMAL(8,4), -- 预测成交量影响

    data_source stock_data.data_source DEFAULT 'CNINFO',
    created_at TIMESTAMP DEFAULT now(),

    CONSTRAINT chk_announcement_importance CHECK (importance_level BETWEEN 1 AND 5)
);

CREATE INDEX idx_announcement_symbol_date ON stock_data.t_company_announcement (symbol, pub_date DESC);
CREATE INDEX idx_announcement_type ON stock_data.t_company_announcement (announcement_type);
CREATE INDEX idx_announcement_importance ON stock_data.t_company_announcement (importance_level);
CREATE INDEX idx_announcement_sentiment ON stock_data.t_company_announcement (sentiment_score) WHERE sentiment_score IS NOT NULL;
CREATE INDEX idx_announcement_keywords ON stock_data.t_company_announcement USING GIN (keywords);

-- ========================================
-- 8. 新闻舆情表
-- ========================================

CREATE TABLE stock_data.t_news_sentiment (
    id BIGSERIAL PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    content TEXT,
    url VARCHAR(1000),
    pub_time TIMESTAMP NOT NULL,
    source VARCHAR(100) NOT NULL,

    -- 相关股票
    symbols VARCHAR(20)[],

    -- 情感分析
    sentiment DECIMAL(4,3) CHECK (sentiment BETWEEN -1 AND 1),
    confidence DECIMAL(4,3) CHECK (confidence BETWEEN 0 AND 1),

    -- 内容分析
    keywords TEXT[],
    topics TEXT[], -- 主题分类
    entities JSONB, -- 实体识别

    -- 向量存储（用于相似度搜索）
    title_embedding VECTOR(768), -- 标题向量
    content_embedding VECTOR(768), -- 内容向量

    -- 影响评分
    market_impact_score DECIMAL(4,3) CHECK (market_impact_score BETWEEN 0 AND 1),

    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_news_sentiment_symbols ON stock_data.t_news_sentiment USING GIN (symbols);
CREATE INDEX idx_news_sentiment_time ON stock_data.t_news_sentiment (pub_time DESC);
CREATE INDEX idx_news_sentiment_sentiment ON stock_data.t_news_sentiment (sentiment);
CREATE INDEX idx_news_sentiment_source ON stock_data.t_news_sentiment (source);

-- 向量索引（需要pgvector扩展）
-- CREATE INDEX idx_news_title_embedding ON stock_data.t_news_sentiment USING ivfflat (title_embedding vector_cosine_ops);
-- CREATE INDEX idx_news_content_embedding ON stock_data.t_news_sentiment USING ivfflat (content_embedding vector_cosine_ops);

-- ========================================
-- 9. 板块分类表
-- ========================================

CREATE TABLE stock_data.t_sector_info (
    id BIGSERIAL PRIMARY KEY,
    sector_code VARCHAR(20) UNIQUE NOT NULL,
    sector_name VARCHAR(200) NOT NULL,
    sector_type VARCHAR(50) NOT NULL, -- 'industry', 'concept', 'region', 'theme'
    parent_code VARCHAR(20),
    level INTEGER DEFAULT 1 CHECK (level BETWEEN 1 AND 5),
    description TEXT,

    -- 板块指标
    stock_count INTEGER DEFAULT 0,
    avg_market_cap DECIMAL(20,2),
    avg_pe DECIMAL(10,2),

    created_at TIMESTAMP DEFAULT now(),
    updated_at TIMESTAMP DEFAULT now(),

    CONSTRAINT chk_sector_level CHECK (level BETWEEN 1 AND 5)
);

CREATE INDEX idx_sector_info_code ON stock_data.t_sector_info (sector_code);
CREATE INDEX idx_sector_info_type ON stock_data.t_sector_info (sector_type);
CREATE INDEX idx_sector_info_parent ON stock_data.t_sector_info (parent_code) WHERE parent_code IS NOT NULL;

-- ========================================
-- 10. 股票板块成员表
-- ========================================

CREATE TABLE stock_data.t_sector_members (
    id BIGSERIAL PRIMARY KEY,
    symbol VARCHAR(20) NOT NULL,
    sector_code VARCHAR(20) NOT NULL,
    weight DECIMAL(8,4) DEFAULT 1.0 CHECK (weight >= 0),
    in_date DATE NOT NULL,
    out_date DATE,
    is_active BOOLEAN DEFAULT TRUE,

    FOREIGN KEY (sector_code) REFERENCES stock_data.t_sector_info(sector_code),

    CONSTRAINT uk_sector_members UNIQUE (symbol, sector_code, in_date)
);

CREATE INDEX idx_sector_members_symbol ON stock_data.t_sector_members (symbol);
CREATE INDEX idx_sector_members_sector ON stock_data.t_sector_members (sector_code);
CREATE INDEX idx_sector_members_active ON stock_data.t_sector_members (is_active, sector_code);

-- ========================================
-- 11. AI推荐结果表
-- ========================================

CREATE TABLE stock_data.t_ai_recommend (
    id BIGSERIAL PRIMARY KEY,
    run_id VARCHAR(50) NOT NULL,
    symbol VARCHAR(20) NOT NULL,
    recommend_date DATE NOT NULL DEFAULT CURRENT_DATE,

    -- 推荐基本信息
    recommend_type VARCHAR(20) DEFAULT 'stock',
    strategy VARCHAR(50) NOT NULL, -- 'ai_topk', 'momentum', 'value', 'growth'
    weight DECIMAL(8,4) NOT NULL CHECK (weight >= 0 AND weight <= 1),

    -- 评分结果
    score DECIMAL(8,4) CHECK (score >= 0 AND score <= 10),
    confidence DECIMAL(4,3) CHECK (confidence >= 0 AND confidence <= 1),
    risk_level VARCHAR(20) CHECK (risk_level IN ('LOW', 'MEDIUM', 'HIGH')),

    -- 推荐理由和解释
    reason TEXT,
    detailed_analysis JSONB,

    -- 特征数据
    features JSONB, -- 输入给模型的特征

    -- 模型信息
    model_name VARCHAR(50) NOT NULL,
    model_version VARCHAR(20) NOT NULL,
    inference_time DECIMAL(10,3), -- 推理耗时（秒）

    -- 后续表现跟踪
    actual_return_1d DECIMAL(8,4),
    actual_return_3d DECIMAL(8,4),
    actual_return_5d DECIMAL(8,4),
    actual_return_10d DECIMAL(8,4),

    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_ai_recommend_run_id ON stock_data.t_ai_recommend (run_id);
CREATE INDEX idx_ai_recommend_symbol_date ON stock_data.t_ai_recommend (symbol, recommend_date DESC);
CREATE INDEX idx_ai_recommend_strategy ON stock_data.t_ai_recommend (strategy);
CREATE INDEX idx_ai_recommend_score ON stock_data.t_ai_recommend (score) WHERE score IS NOT NULL;
CREATE INDEX idx_ai_recommend_features ON stock_data.t_ai_recommend USING GIN (features);

-- ========================================
-- 12. 回测结果表
-- ========================================

CREATE TABLE stock_data.t_backtest_result (
    id BIGSERIAL PRIMARY KEY,
    run_id VARCHAR(50) NOT NULL,
    strategy_name VARCHAR(100) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,

    -- 基础参数
    initial_capital DECIMAL(20,2) DEFAULT 1000000,
    final_capital DECIMAL(20,2),
    benchmark VARCHAR(20) DEFAULT '000300.SH',

    -- 收益指标
    total_return DECIMAL(8,4),
    annualized_return DECIMAL(8,4),
    cumulative_return DECIMAL(8,4),

    -- 风险指标
    max_drawdown DECIMAL(8,4),
    volatility DECIMAL(8,4),
    beta DECIMAL(8,4),
    alpha DECIMAL(8,4),

    -- 风险调整收益指标
    sharpe_ratio DECIMAL(8,4),
    sortino_ratio DECIMAL(8,4),
    calmar_ratio DECIMAL(8,4),
    information_ratio DECIMAL(8,4),

    -- 交易指标
    win_rate DECIMAL(8,4),
    profit_loss_ratio DECIMAL(8,4),
    max_consecutive_losses INTEGER,
    max_consecutive_wins INTEGER,

    -- 交易成本
    total_commission DECIMAL(20,2),
    total_slippage DECIMAL(20,2),
    total_tax DECIMAL(20,2),

    -- 详细数据（JSONB存储）
    metrics JSONB, -- 其他详细指标
    curve JSONB, -- 收益曲线数据点
    positions JSONB, -- 持仓历史
    trades JSONB, -- 交易记录
    daily_returns JSONB, -- 每日收益率
    rolling_metrics JSONB, -- 滚动指标

    -- 执行信息
    execution_time DECIMAL(10,3), -- 执行时间（秒）
    data_points INTEGER, -- 数据点数量

    created_at TIMESTAMP DEFAULT now(),

    CONSTRAINT chk_backtest_return CHECK (total_return >= -1),
    CONSTRAINT chk_backtest_drawdown CHECK (max_drawdown <= 0),
    CONSTRAINT chk_backtest_rate CHECK (win_rate >= 0 AND win_rate <= 1)
);

CREATE INDEX idx_backtest_result_run_id ON stock_data.t_backtest_result (run_id);
CREATE INDEX idx_backtest_result_strategy ON stock_data.t_backtest_result (strategy_name);
CREATE INDEX idx_backtest_result_dates ON stock_data.t_backtest_result (start_date, end_date);
CREATE INDEX idx_backtest_result_sharpe ON stock_data.t_backtest_result (sharpe_ratio) WHERE sharpe_ratio IS NOT NULL;
CREATE INDEX idx_backtest_result_metrics ON stock_data.t_backtest_result USING GIN (metrics);

-- ========================================
-- 13. 流程执行追踪表
-- ========================================

CREATE TABLE audit.t_run_trace (
    id BIGSERIAL PRIMARY KEY,
    run_id VARCHAR(50) NOT NULL,
    node_id VARCHAR(50) NOT NULL,
    node_type VARCHAR(30) NOT NULL, -- 'http', 'python', 'llm', 'database'

    -- 执行时间
    start_time TIMESTAMP NOT NULL,
    end_time TIMESTAMP,
    duration DECIMAL(10,3), -- 执行时长（秒）

    -- 执行状态
    status VARCHAR(20) NOT NULL CHECK (status IN ('PENDING', 'RUNNING', 'SUCCESS', 'FAILED', 'CANCELLED', 'SKIPPED')),
    error_code VARCHAR(50),
    error_message TEXT,

    -- 输入输出数据
    input_data JSONB,
    output_data JSONB,
    output_preview TEXT, -- 输出预览（前1000字符）

    -- 性能指标
    cpu_usage DECIMAL(5,2),
    memory_usage DECIMAL(10,2),
    network_io DECIMAL(10,2),

    -- 质量指标
    data_quality_score DECIMAL(5,2),
    output_size INTEGER,

    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_run_trace_run_id ON audit.t_run_trace (run_id);
CREATE INDEX idx_run_trace_node_time ON audit.t_run_trace (node_id, start_time DESC);
CREATE INDEX idx_run_trace_status ON audit.t_run_trace (status);
CREATE INDEX idx_run_trace_duration ON audit.t_run_trace (duration) WHERE duration IS NOT NULL;
CREATE INDEX idx_run_trace_input_data ON audit.t_run_trace USING GIN (input_data);

-- ========================================
-- 14. 运行审计表
-- ========================================

CREATE TABLE audit.t_run_audit (
    id BIGSERIAL PRIMARY KEY,
    run_id VARCHAR(50) UNIQUE NOT NULL,
    flow_name VARCHAR(100) NOT NULL,
    project_name VARCHAR(50) DEFAULT 'stock_ai',

    -- 触发信息
    trigger_type VARCHAR(20) DEFAULT 'manual', -- 'manual', 'schedule', 'api', 'event'
    trigger_by VARCHAR(50),
    trigger_source VARCHAR(100),

    -- 输入参数
    params JSONB NOT NULL,

    -- 执行状态
    status audit.run_status DEFAULT 'PENDING',
    start_time TIMESTAMP NOT NULL,
    end_time TIMESTAMP,
    total_duration DECIMAL(10,3),

    -- 节点统计
    node_count INTEGER DEFAULT 0,
    success_count INTEGER DEFAULT 0,
    failed_count INTEGER DEFAULT 0,
    skipped_count INTEGER DEFAULT 0,

    -- 模型信息
    model_name VARCHAR(50),
    model_version VARCHAR(20),
    code_hash VARCHAR(40), -- git commit hash

    -- 数据版本信息
    data_snapshot_uri TEXT,
    data_version_hash VARCHAR(40),

    -- 输出结果
    report_uri TEXT,
    result_summary JSONB,
    final_metrics JSONB,

    -- 质量评估
    overall_quality_score DECIMAL(5,2),
    success_rate DECIMAL(5,2),

    -- 成本统计
    api_calls_used INTEGER,
    compute_time_seconds DECIMAL(10,3),

    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_run_audit_run_id ON audit.t_run_audit (run_id);
CREATE INDEX idx_run_audit_flow_time ON audit.t_run_audit (flow_name, start_time DESC);
CREATE INDEX idx_run_audit_status ON audit.t_run_audit (status);
CREATE INDEX idx_run_audit_trigger ON audit.t_run_audit (trigger_type, start_time DESC);
CREATE INDEX idx_run_audit_params ON audit.t_run_audit USING GIN (params);

-- ========================================
-- 15. 数据质量监控表
-- ========================================

CREATE TABLE audit.t_data_quality_log (
    id BIGSERIAL PRIMARY KEY,
    table_name VARCHAR(100) NOT NULL,
    check_date DATE NOT NULL,

    -- 质量指标
    total_records INTEGER,
    valid_records INTEGER,
    invalid_records INTEGER,
    duplicate_records INTEGER,

    -- 质量评分
    completeness_score DECIMAL(5,2),
    accuracy_score DECIMAL(5,2),
    timeliness_score DECIMAL(5,2),
    consistency_score DECIMAL(5,2),
    overall_score DECIMAL(5,2),

    -- 问题详情
    quality_issues JSONB,
    recommendations JSONB,

    -- 处理状态
    status VARCHAR(20) DEFAULT 'OPEN', -- 'OPEN', 'IN_PROGRESS', 'RESOLVED', 'IGNORED'
    assigned_to VARCHAR(50),
    resolved_at TIMESTAMP,

    created_at TIMESTAMP DEFAULT now()
);

CREATE INDEX idx_data_quality_table_date ON audit.t_data_quality_log (table_name, check_date DESC);
CREATE INDEX idx_data_quality_score ON audit.t_data_quality_log (overall_score);
CREATE INDEX idx_data_quality_status ON audit.t_data_quality_log (status);

-- ========================================
-- 16. 系统配置表（已在init_database.sql中创建）
-- ========================================

-- 创建触发器：自动更新updated_at
CREATE TRIGGER stock_info_updated_at
    BEFORE UPDATE ON stock_data.t_stock_info
    FOR EACH ROW
    EXECUTE FUNCTION stock_data.update_updated_at_column();

CREATE TRIGGER trading_calendar_updated_at
    BEFORE UPDATE ON stock_data.t_trading_calendar
    FOR EACH ROW
    EXECUTE FUNCTION stock_data.update_updated_at_column();

CREATE TRIGGER financial_report_updated_at
    BEFORE UPDATE ON stock_data.t_financial_report
    FOR EACH ROW
    EXECUTE FUNCTION stock_data.update_updated_at_column();

CREATE TRIGGER sector_info_updated_at
    BEFORE UPDATE ON stock_data.t_sector_info
    FOR EACH ROW
    EXECUTE FUNCTION stock_data.update_updated_at_column();

-- 创建数据质量约束
ALTER TABLE stock_data.t_ai_recommend ADD CONSTRAINT chk_ai_recommend_weight
CHECK (weight >= 0 AND weight <= 1);

ALTER TABLE stock_data.t_ai_recommend ADD CONSTRAINT chk_ai_recommend_score
CHECK (score >= 0 AND score <= 10);

-- 创建外键约束
ALTER TABLE stock_data.t_ai_recommend ADD CONSTRAINT fk_ai_recommend_symbol
FOREIGN KEY (symbol) REFERENCES stock_data.t_stock_info(symbol) ON DELETE CASCADE;

ALTER TABLE stock_data.t_financial_report ADD CONSTRAINT fk_financial_report_symbol
FOREIGN KEY (symbol) REFERENCES stock_data.t_stock_info(symbol) ON DELETE CASCADE;

ALTER TABLE stock_data.t_financial_indicators ADD CONSTRAINT fk_financial_indicators_symbol
FOREIGN KEY (symbol) REFERENCES stock_data.t_stock_info(symbol) ON DELETE CASCADE;

ALTER TABLE stock_data.t_company_announcement ADD CONSTRAINT fk_announcement_symbol
FOREIGN KEY (symbol) REFERENCES stock_data.t_stock_info(symbol) ON DELETE CASCADE;

-- 插入初始数据
INSERT INTO stock_data.t_trading_calendar (trade_date, is_trading_day, market) VALUES
('2024-01-01', FALSE, 'SZ'),
('2024-01-01', FALSE, 'SH'),
('2024-01-02', TRUE, 'SZ'),
('2024-01-02', TRUE, 'SH')
ON CONFLICT (trade_date) DO NOTHING;

-- 插入示例股票信息
INSERT INTO stock_data.t_stock_info (symbol, name, market, industry, list_date) VALUES
('000001.SZ', '平安银行', 'SZ', '银行', '1991-04-03'),
('000002.SZ', '万科A', 'SZ', '房地产', '1991-01-29'),
('600519.SH', '贵州茅台', 'SH', '白酒', '2001-08-27'),
('000858.SZ', '五粮液', 'SZ', '白酒', '1998-04-27')
ON CONFLICT (symbol) DO NOTHING;

COMMIT;

-- 输出创建完成信息
DO $$
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE '核心数据表创建完成';
    RAISE NOTICE '已创建表数量: 16个核心业务表';
    RAISE NOTICE 'Schema: stock_data(10个), audit(3个), config(1个)';
    RAISE NOTICE '分区表: t_stock_daily (按月分区)';
    RAISE NOTICE '约束: 完整的数据完整性和业务约束';
    RAISE NOTICE '索引: 优化查询性能的复合索引';
    RAISE NOTICE '========================================';
END $$;