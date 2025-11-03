-- ========================================
-- LJWX Stock AI 2.0 - 示例数据初始化脚本
-- 创建时间: 2025-11-03
-- 版本: v2.0.0
-- 描述: 插入示例数据用于开发和测试
-- ========================================

\c stock_ai;

-- ========================================
-- 1. 扩展股票基础信息
-- ========================================

INSERT INTO stock_data.t_stock_info (symbol, name, market, industry, sector, list_date, total_shares, circulating_shares, market_cap) VALUES
-- 白酒行业
('600809.SH', '山西汾酒', 'SH', '白酒', '白酒', '1994-01-06', 865743333, 865743333, 285000000000),
('000568.SZ', '泸州老窖', 'SZ', '白酒', '白酒', '1994-05-09', 1472675985, 1472675985, 320000000000),

-- 科技行业
('000002.SZ', '万科A', 'SZ', '房地产', '房地产', '1991-01-29', 11039152000, 11039152000, 230000000000),
('000001.SZ', '平安银行', 'SZ', '银行', '银行', '1991-04-03', 19405918198, 19405918198, 210000000000),
('600036.SH', '招商银行', 'SH', '银行', '银行', '2002-04-09', 25219845060, 25219845060, 980000000000),

-- 新能源
('300750.SZ', '宁德时代', 'SZ', '电池', '新能源', '2018-06-11', 2431259497, 2431259497, 1100000000000),
('002594.SZ', '比亚迪', 'SZ', '新能源汽车', '新能源汽车', '2011-06-30', 2938764125, 2938764125, 850000000000),

-- 医药生物
('000858.SZ', '五粮液', 'SZ', '白酒', '白酒', '1998-04-27', 3868150000, 3868150000, 950000000000),
('300760.SZ', '迈瑞医疗', 'SZ', '医疗器械', '医药生物', '2018-10-16', 1207129285, 1207129285, 450000000000),

-- 消费品
('002415.SZ', '海康威视', 'SZ', '安防', '电子', '2010-05-20', 9342698685, 9342698685, 380000000000),
('600276.SH', '恒瑞医药', 'SH', '化学制药', '医药生物', '2000-10-18', 6373787389, 6373787389, 320000000000),

-- 金融科技
('600570.SH', '恒生电子', 'SH', '软件服务', '计算机', '2003-11-18', 5808457434, 5808457434, 650000000000),
('300059.SZ', '东方财富', 'SZ', '证券软件', '计算机', '2010-03-19', 15477582545, 15477582545, 280000000000)

ON CONFLICT (symbol) DO NOTHING;

-- ========================================
-- 2. 扩展交易日历
-- ========================================

INSERT INTO stock_data.t_trading_calendar (trade_date, is_trading_day, market) VALUES
-- 2024年11月交易日
('2024-11-01', TRUE, 'SZ'), ('2024-11-01', TRUE, 'SH'),
('2024-11-04', TRUE, 'SZ'), ('2024-11-04', TRUE, 'SH'),
('2024-11-05', TRUE, 'SZ'), ('2024-11-05', TRUE, 'SH'),
('2024-11-06', TRUE, 'SZ'), ('2024-11-06', TRUE, 'SH'),
('2024-11-07', TRUE, 'SZ'), ('2024-11-07', TRUE, 'SH'),
('2024-11-08', TRUE, 'SZ'), ('2024-11-08', TRUE, 'SH'),
('2024-11-11', TRUE, 'SZ'), ('2024-11-11', TRUE, 'SH'),
('2024-11-12', TRUE, 'SZ'), ('2024-11-12', TRUE, 'SH'),
('2024-11-13', TRUE, 'SZ'), ('2024-11-13', TRUE, 'SH'),
('2024-11-14', TRUE, 'SZ'), ('2024-11-14', TRUE, 'SH'),
('2024-11-15', TRUE, 'SZ'), ('2024-11-15', TRUE, 'SH'),
('2024-11-18', TRUE, 'SZ'), ('2024-11-18', TRUE, 'SH'),
('2024-11-19', TRUE, 'SZ'), ('2024-11-19', TRUE, 'SH'),
('2024-11-20', TRUE, 'SZ'), ('2024-11-20', TRUE, 'SH'),
('2024-11-21', TRUE, 'SZ'), ('2024-11-21', TRUE, 'SH'),
('2024-11-22', TRUE, 'SZ'), ('2024-11-22', TRUE, 'SH'),
('2024-11-25', TRUE, 'SZ'), ('2024-11-25', TRUE, 'SH'),
('2024-11-26', TRUE, 'SZ'), ('2024-11-26', TRUE, 'SH'),
('2024-11-27', TRUE, 'SZ'), ('2024-11-27', TRUE, 'SH'),
('2024-11-28', TRUE, 'SZ'), ('2024-11-28', TRUE, 'SH'),
('2024-11-29', TRUE, 'SZ'), ('2024-11-29', TRUE, 'SH'),

-- 2024年12月交易日
('2024-12-02', TRUE, 'SZ'), ('2024-12-02', TRUE, 'SH'),
('2024-12-03', TRUE, 'SZ'), ('2024-12-03', TRUE, 'SH'),
('2024-12-04', TRUE, 'SZ'), ('2024-12-04', TRUE, 'SH'),
('2024-12-05', TRUE, 'SZ'), ('2024-12-05', TRUE, 'SH'),
('2024-12-06', TRUE, 'SZ'), ('2024-12-06', TRUE, 'SH'),
('2024-12-09', TRUE, 'SZ'), ('2024-12-09', TRUE, 'SH'),
('2024-12-10', TRUE, 'SZ'), ('2024-12-10', TRUE, 'SH'),
('2024-12-11', TRUE, 'SZ'), ('2024-12-11', TRUE, 'SH'),
('2024-12-12', TRUE, 'SZ'), ('2024-12-12', TRUE, 'SH'),
('2024-12-13', TRUE, 'SZ'), ('2024-12-13', TRUE, 'SH'),
('2024-12-16', TRUE, 'SZ'), ('2024-12-16', TRUE, 'SH'),
('2024-12-17', TRUE, 'SZ'), ('2024-12-17', TRUE, 'SH'),
('2024-12-18', TRUE, 'SZ'), ('2024-12-18', TRUE, 'SH'),
('2024-12-19', TRUE, 'SZ'), ('2024-12-19', TRUE, 'SH'),
('2024-12-20', TRUE, 'SZ'), ('2024-12-20', TRUE, 'SH'),
('2024-12-23', TRUE, 'SZ'), ('2024-12-23', TRUE, 'SH'),
('2024-12-24', TRUE, 'SZ'), ('2024-12-24', TRUE, 'SH'),
('2024-12-25', FALSE, 'SZ', '圣诞节'), ('2024-12-25', FALSE, 'SH', '圣诞节'),
('2024-12-26', TRUE, 'SZ'), ('2024-12-26', TRUE, 'SH'),
('2024-12-27', TRUE, 'SZ'), ('2024-12-27', TRUE, 'SH'),
('2024-12-30', TRUE, 'SZ'), ('2024-12-30', TRUE, 'SH'),
('2024-12-31', TRUE, 'SZ'), ('2024-12-31', TRUE, 'SH')

ON CONFLICT (trade_date, market) DO NOTHING;

-- ========================================
-- 3. 生成示例日线数据
-- ========================================

-- 创建函数生成随机股价数据
CREATE OR REPLACE FUNCTION stock_data.generate_sample_price_data(
    p_symbol VARCHAR(20),
    p_start_date DATE,
    p_end_date DATE,
    p_initial_price DECIMAL(10,2),
    p_volatility DECIMAL(5,4) DEFAULT 0.02
) RETURNS VOID AS $$
DECLARE
    current_date DATE;
    current_price DECIMAL(10,2);
    previous_price DECIMAL(10,2);
    day_return DECIMAL(8,6);
    high_price DECIMAL(10,2);
    low_price DECIMAL(10,2);
    volume BIGINT;
    amount DECIMAL(20,2);
BEGIN
    current_date := p_start_date;
    current_price := p_initial_price;

    WHILE current_date <= p_end_date LOOP
        -- 检查是否为交易日
        IF EXISTS (SELECT 1 FROM stock_data.t_trading_calendar
                   WHERE trade_date = current_date AND is_trading_day = TRUE) THEN

            -- 生成随机收益率（正态分布近似）
            day_return := (RANDOM() - 0.5) * 2 * p_volatility * 3;

            -- 计算当日价格
            previous_price := current_price;
            current_price := previous_price * (1 + day_return);

            -- 确保价格为正
            current_price := GREATEST(current_price, 1.00);

            -- 生成高低价
            high_price := current_price * (1 + ABS(RANDOM() - 0.5) * 0.02);
            low_price := current_price * (1 - ABS(RANDOM() - 0.5) * 0.02);

            -- 生成成交量（随机）
            volume := FLOOR(RANDOM() * 10000000 + 1000000);
            amount := current_price * volume;

            -- 插入数据
            INSERT INTO stock_data.t_stock_daily (
                symbol, trade_date, open, high, low, close, volume, amount,
                data_source, data_quality_score
            ) VALUES (
                p_symbol, current_date, previous_price, high_price, low_price, current_price,
                volume, amount, 'SIMULATED', 95.5
            ) ON CONFLICT (symbol, trade_date) DO NOTHING;
        END IF;

        current_date := current_date + INTERVAL '1 day';
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- 为主要股票生成示例数据
SELECT stock_data.generate_sample_price_data('600519.SH', '2024-11-01', '2024-12-31', 1650.00, 0.025);
SELECT stock_data.generate_sample_price_data('000858.SZ', '2024-11-01', '2024-12-31', 145.00, 0.030);
SELECT stock_data.generate_sample_price_data('000001.SZ', '2024-11-01', '2024-12-31', 12.50, 0.020);
SELECT stock_data.generate_sample_price_data('300750.SZ', '2024-11-01', '2024-12-31', 185.00, 0.035);
SELECT stock_data.generate_sample_price_data('002594.SZ', '2024-11-01', '2024-12-31', 285.00, 0.040);

-- ========================================
-- 4. 生成示例财务数据
-- ========================================

INSERT INTO stock_data.t_financial_report (
    symbol, report_date, report_type, report_period,
    total_revenue, net_profit, total_assets, total_liabilities, shareholders_equity,
    earnings_per_share, roe, roa, debt_ratio, current_ratio,
    publish_date, data_source
) VALUES
-- 贵州茅台2024年三季报
('600519.SH', '2024-09-30', 'Q3', '2024Q3',
  105200000000, 53000000000, 2500000000000, 800000000000, 1700000000000,
  42.25, 0.312, 0.212, 0.320, 2.85, '2024-10-25', 'TUSHARE'),

-- 五粮液2024年三季报
('000858.SZ', '2024-09-30', 'Q3', '2024Q3',
  72500000000, 26500000000, 1800000000000, 550000000000, 1250000000000,
  6.85, 0.212, 0.147, 0.306, 2.45, '2024-10-28', 'TUSHARE'),

-- 平安银行2024年三季报
('000001.SZ', '2024-09-30', 'Q3', '2024Q3',
  145000000000, 37500000000, 5200000000000, 4800000000000, 400000000000,
  1.93, 0.094, 0.007, 0.923, 1.15, '2024-10-24', 'TUSHARE'),

-- 宁德时代2024年三季报
('300750.SZ', '2024-09-30', 'Q3', '2024Q3',
  298000000000, 105000000000, 850000000000, 350000000000, 500000000000,
  4.32, 0.210, 0.124, 0.412, 1.65, '2024-10-26', 'TUSHARE'),

-- 比亚迪2024年三季报
('002594.SZ', '2024-09-30', 'Q3', '2024Q3',
  520000000000, 25000000000, 750000000000, 450000000000, 300000000000,
  0.85, 0.083, 0.033, 0.600, 1.25, '2024-10-30', 'TUSHARE')

ON CONFLICT (symbol, report_date, report_type) DO NOTHING;

-- ========================================
-- 5. 生成示例财务指标数据
-- ========================================

INSERT INTO stock_data.t_financial_indicators (
    symbol, trade_date, pe, pe_ttm, pb, ps, ps_ttm,
    total_market_cap, circulating_market_cap,
    roe, roa, debt_to_asset, current_ratio,
    dividend_yield, data_source
) VALUES
('600519.SH', '2024-11-01', 28.5, 30.2, 8.8, 15.6, 16.2, 2850000000000, 2850000000000, 0.312, 0.212, 0.320, 2.85, 1.25, 'TUSHARE'),
('600519.SH', '2024-12-01', 29.2, 31.1, 9.0, 16.0, 16.8, 2920000000000, 2920000000000, 0.312, 0.212, 0.320, 2.85, 1.25, 'TUSHARE'),

('000858.SZ', '2024-11-01', 18.5, 19.8, 5.2, 4.8, 5.1, 950000000000, 950000000000, 0.212, 0.147, 0.306, 2.45, 2.15, 'TUSHARE'),
('000858.SZ', '2024-12-01', 19.1, 20.5, 5.4, 5.0, 5.3, 980000000000, 980000000000, 0.212, 0.147, 0.306, 2.45, 2.15, 'TUSHARE'),

('000001.SZ', '2024-11-01', 6.2, 6.8, 0.9, 1.8, 1.9, 210000000000, 210000000000, 0.094, 0.007, 0.923, 1.15, 3.85, 'TUSHARE'),
('000001.SZ', '2024-12-01', 6.5, 7.1, 0.95, 1.9, 2.0, 220000000000, 220000000000, 0.094, 0.007, 0.923, 1.15, 3.85, 'TUSHARE'),

('300750.SZ', '2024-11-01', 35.8, 38.2, 4.5, 6.2, 6.5, 1100000000000, 1100000000000, 0.210, 0.124, 0.412, 1.65, 0.85, 'TUSHARE'),
('300750.SZ', '2024-12-01', 37.2, 39.8, 4.7, 6.5, 6.8, 1150000000000, 1150000000000, 0.210, 0.124, 0.412, 1.65, 0.85, 'TUSHARE'),

('002594.SZ', '2024-11-01', 45.5, 48.2, 2.8, 1.9, 2.1, 850000000000, 850000000000, 0.083, 0.033, 0.600, 1.25, 0.45, 'TUSHARE'),
('002594.SZ', '2024-12-01', 47.1, 50.1, 2.9, 2.0, 2.2, 880000000000, 880000000000, 0.083, 0.033, 0.600, 1.25, 0.45, 'TUSHARE')

ON CONFLICT (symbol, trade_date) DO NOTHING;

-- ========================================
-- 6. 生成示例公司公告数据
-- ========================================

INSERT INTO stock_data.t_company_announcement (
    symbol, title, pub_date, announcement_type, importance_level,
    sentiment_score, sentiment_confidence, keywords, url, data_source
) VALUES
('600519.SH', '贵州茅台：2024年第三季度报告', '2024-10-25 19:00:00', '定期报告', 5,
 0.75, 0.92, ARRAY['业绩', '增长', '净利润'], 'http://www.cninfo.com.cn/new/disclosure/stock?stockCode=600519', 'CNINFO'),

('600519.SH', '贵州茅台：关于调整部分产品价格的公告', '2024-11-15 16:30:00', '其他', 4,
 0.45, 0.88, ARRAY['提价', '产品', '调整'], 'http://www.cninfo.com.cn/new/disclosure/stock?stockCode=600519', 'CNINFO'),

('000858.SZ', '五粮液：2024年第三季度报告', '2024-10-28 18:30:00', '定期报告', 5,
 0.68, 0.90, ARRAY['业绩', '营收', '白酒'], 'http://www.cninfo.com.cn/new/disclosure/stock?stockCode=000858', 'CNINFO'),

('000001.SZ', '平安银行：2024年第三季度报告', '2024-10-24 19:30:00', '定期报告', 5,
 0.32, 0.85, ARRAY['银行', '业绩', '净利润'], 'http://www.cninfo.com.cn/new/disclosure/stock?stockCode=000001', 'CNINFO'),

('300750.SZ', '宁德时代：2024年第三季度报告', '2024-10-26 18:00:00', '定期报告', 5,
 0.58, 0.89, ARRAY['电池', '新能源', '业绩'], 'http://www.cninfo.com.cn/new/disclosure/stock?stockCode=300750', 'CNINFO'),

('300750.SZ', '宁德时代：关于投资建设海外生产基地的公告', '2024-11-20 15:00:00', '其他', 4,
 0.52, 0.87, ARRAY['投资', '海外', '扩产'], 'http://www.cninfo.com.cn/new/disclosure/stock?stockCode=300750', 'CNINFO'),

('002594.SZ', '比亚迪：2024年第三季度报告', '2024-10-30 18:30:00', '定期报告', 5,
 0.65, 0.91, ARRAY['新能源汽车', '销量', '业绩'], 'http://www.cninfo.com.cn/new/disclosure/stock?stockCode=002594', 'CNINFO'),

('002594.SZ', '比亚迪：10月销量快报', '2024-11-05 16:00:00', '业绩快报', 3,
 0.72, 0.93, ARRAY['销量', '新能源汽车', '增长'], 'http://www.cninfo.com.cn/new/disclosure/stock?stockCode=002594', 'CNINFO')

ON CONFLICT DO NOTHING;

-- ========================================
-- 7. 生成示例板块数据
-- ========================================

-- 插入板块信息
INSERT INTO stock_data.t_sector_info (sector_code, sector_name, sector_type, level) VALUES
('C26', '白酒', 'industry', 2),
('C30', '食品饮料', 'industry', 1),
('C38', '银行', 'industry', 1),
('C39', '非银金融', 'industry', 1),
('C41', '新能源汽车', 'concept', 2),
('C42', '新能源', 'industry', 1),
('C43', '锂电池', 'concept', 2),
('C44', '医药生物', 'industry', 1),
('C45', '医疗器械', 'concept', 2),
('C46', '化学制药', 'concept', 2),
('C47', '电子', 'industry', 1),
('C48', '安防', 'concept', 2),
('C49', '计算机', 'industry', 1),
('C50', '软件服务', 'concept', 2),
('C51', '证券软件', 'concept', 3)

ON CONFLICT (sector_code) DO NOTHING;

-- 插入板块成员关系
INSERT INTO stock_data.t_sector_members (symbol, sector_code, weight, in_date, is_active) VALUES
('600519.SH', 'C26', 1.0, '2024-01-01', TRUE),
('600519.SH', 'C30', 0.8, '2024-01-01', TRUE),
('600809.SH', 'C26', 0.9, '2024-01-01', TRUE),
('600809.SH', 'C30', 0.7, '2024-01-01', TRUE),
('000858.SZ', 'C26', 0.95, '2024-01-01', TRUE),
('000858.SZ', 'C30', 0.85, '2024-01-01', TRUE),
('568.SZ', 'C26', 0.85, '2024-01-01', TRUE),
('568.SZ', 'C30', 0.75, '2024-01-01', TRUE),

('000001.SZ', 'C38', 1.0, '2024-01-01', TRUE),
('600036.SH', 'C38', 1.0, '2024-01-01', TRUE),

('002594.SZ', 'C41', 1.0, '2024-01-01', TRUE),
('002594.SZ', 'C42', 0.9, '2024-01-01', TRUE),
('300750.SZ', 'C43', 1.0, '2024-01-01', TRUE),
('300750.SZ', 'C42', 0.8, '2024-01-01', TRUE),

('300760.SZ', 'C45', 1.0, '2024-01-01', TRUE),
('300760.SZ', 'C44', 0.8, '2024-01-01', TRUE),
('600276.SH', 'C46', 1.0, '2024-01-01', TRUE),
('600276.SH', 'C44', 0.9, '2024-01-01', TRUE),

('002415.SZ', 'C48', 1.0, '2024-01-01', TRUE),
('002415.SZ', 'C47', 0.8, '2024-01-01', TRUE),

('600570.SH', 'C50', 1.0, '2024-01-01', TRUE),
('600570.SH', 'C49', 0.9, '2024-01-01', TRUE),
('300059.SZ', 'C51', 1.0, '2024-01-01', TRUE),
('300059.SZ', 'C50', 0.85, '2024-01-01', TRUE)

ON CONFLICT (symbol, sector_code, in_date) DO NOTHING;

-- ========================================
-- 8. 生成示例AI推荐数据
-- ========================================

INSERT INTO stock_data.t_ai_recommend (
    run_id, symbol, recommend_date, strategy, weight, score, confidence, risk_level,
    reason, features, model_name, model_version, inference_time
) VALUES
-- AI推荐示例1: 价值投资策略
('2024-11-01T10:00:00Z-stockai-001', '600519.SH', '2024-11-01', 'ai_topk', 0.25, 8.5, 0.92, 'LOW',
 '基本面稳健，品牌价值突出，ROE连续多年保持在30%以上，当前估值相对合理',
 '{"pe_ratio": 29.2, "pb_ratio": 9.0, "roe": 0.312, "momentum_20d": 0.025, "volume_ratio": 1.2}',
 'qwen2.5-coder', 'v2.1.0', 2.45),

('2024-11-01T10:00:00Z-stockai-001', '000858.SZ', '2024-11-01', 'ai_topk', 0.20, 7.8, 0.88, 'LOW',
 '白酒行业龙头，产品结构持续优化，渠道改革效果显现，业绩增长确定性高',
 '{"pe_ratio": 19.1, "pb_ratio": 5.4, "roe": 0.212, "momentum_20d": 0.032, "volume_ratio": 1.1}',
 'qwen2.5-coder', 'v2.1.0', 2.12),

('2024-11-01T10:00:00Z-stockai-001', '300750.SZ', '2024-11-01', 'ai_topk', 0.18, 8.2, 0.90, 'MEDIUM',
 '全球动力电池龙头，技术优势明显，海外扩张加速，新能源行业长期前景向好',
 '{"pe_ratio": 37.2, "pb_ratio": 4.7, "roe": 0.210, "momentum_20d": 0.045, "volume_ratio": 1.5}',
 'qwen2.5-coder', 'v2.1.0', 2.67),

('2024-11-01T10:00:00Z-stockai-001', '000001.SZ', '2024-11-01', 'ai_topk', 0.15, 6.5, 0.85, 'MEDIUM',
 '零售银行特色明显，资产质量改善，数字化转型成效显著，估值处于历史低位',
 '{"pe_ratio": 6.5, "pb_ratio": 0.95, "roe": 0.094, "momentum_20d": 0.018, "volume_ratio": 1.0}',
 'qwen2.5-coder', 'v2.1.0', 1.98),

('2024-11-01T10:00:00Z-stockai-001', '002594.SZ', '2024-11-01', 'ai_topk', 0.12, 7.5, 0.87, 'MEDIUM',
 '新能源汽车全产业链布局，技术集成优势强，海外市场拓展顺利，销量持续增长',
 '{"pe_ratio": 47.1, "pb_ratio": 2.9, "roe": 0.083, "momentum_20d": 0.065, "volume_ratio": 1.8}',
 'qwen2.5-coder', 'v2.1.0', 2.89),

-- AI推荐示例2: 动量策略
('2024-11-02T10:00:00Z-stockai-002', '002594.SZ', '2024-11-02', 'momentum', 0.30, 8.8, 0.91, 'MEDIUM',
 '短期动量强劲，技术形态良好，成交量放大，突破关键阻力位',
 '{"momentum_5d": 0.085, "momentum_20d": 0.065, "rsi": 68.5, "volume_ratio": 2.1, "breakout_signal": true}',
 'deepseek-r1', 'v1.8.0', 2.34),

('2024-11-02T10:00:00Z-stockai-002', '300750.SZ', '2024-11-02', 'momentum', 0.25, 8.1, 0.89, 'MEDIUM',
 '板块轮动效应明显，新能源板块资金流入加速，技术指标多头排列',
 '{"momentum_5d": 0.075, "momentum_20d": 0.045, "rsi": 65.2, "volume_ratio": 1.9, "sector_trend": "UP"}',
 'deepseek-r1', 'v1.8.0', 2.67),

('2024-11-02T10:00:00Z-stockai-002', '600519.SH', '2024-11-02', 'momentum', 0.20, 6.8, 0.82, 'LOW',
 '防御性品种，震荡市中表现相对稳定，但短期动量一般',
 '{"momentum_5d": 0.015, "momentum_20d": 0.025, "rsi": 52.3, "volume_ratio": 0.9, "defensive_score": 8.5}',
 'deepseek-r1', 'v1.8.0', 2.12)

ON CONFLICT DO NOTHING;

-- ========================================
-- 9. 生成示例回测结果数据
-- ========================================

INSERT INTO stock_data.t_backtest_result (
    run_id, strategy_name, start_date, end_date, initial_capital, final_capital,
    total_return, annualized_return, max_drawdown, sharpe_ratio, sortino_ratio,
    win_rate, profit_loss_ratio, total_commission, total_slippage,
    metrics, curve, execution_time, data_points
) VALUES
('2024-11-01T10:00:00Z-stockai-001', 'ai_topk', '2024-01-02', '2024-11-01',
 1000000.00, 1256800.00,
 0.2568, 0.2805, -0.0845, 1.35, 1.89,
 0.65, 1.45, 3250.00, 1800.00,
 '{"volatility": 0.182, "beta": 0.85, "alpha": 0.0234, "tracking_error": 0.0892, "information_ratio": 0.89}',
 '[{"date": "2024-01-02", "portfolio_value": 1000000, "benchmark_value": 1000000}, {"date": "2024-11-01", "portfolio_value": 1256800, "benchmark_value": 1185600}]',
 156.7, 213),

('2024-11-02T10:00:00Z-stockai-002', 'momentum', '2024-01-02', '2024-11-01',
 1000000.00, 1183200.00,
 0.1832, 0.1978, -0.1256, 1.12, 1.56,
 0.58, 1.28, 4100.00, 2200.00,
 '{"volatility": 0.215, "beta": 1.12, "alpha": -0.0089, "tracking_error": 0.1024, "information_ratio": -0.34}',
 '[{"date": "2024-01-02", "portfolio_value": 1000000, "benchmark_value": 1000000}, {"date": "2024-11-01", "portfolio_value": 1183200, "benchmark_value": 1185600}]',
 198.3, 213)

ON CONFLICT (run_id) DO NOTHING;

-- ========================================
-- 10. 生成示例流程追踪数据
-- ========================================

INSERT INTO audit.t_run_trace (
    run_id, node_id, node_type, start_time, end_time, duration, status,
    input_data, output_data, cpu_usage, memory_usage
) VALUES
-- 第一个流程的追踪数据
('2024-11-01T10:00:00Z-stockai-001', 'prepare_params', 'python', '2024-11-01 10:00:00', '2024-11-01 10:00:03', 3.2, 'SUCCESS',
 '{"symbols": ["600519.SH", "000858.SZ", "300750.SZ", "000001.SZ", "002594.SZ"], "strategy": "ai_topk"}',
 '{"run_id": "2024-11-01T10:00:00Z-stockai-001", "k": 5, "start_date": "2024-01-01", "end_date": "2024-11-01"}',
 25.5, 512000000),

('2024-11-01T10:00:00Z-stockai-001', 'fetch_data', 'http', '2024-11-01 10:00:03', '2024-11-01 10:02:45', 162.8, 'SUCCESS',
 '{"run_id": "2024-11-01T10:00:00Z-stockai-001", "symbols": ["600519.SH", "000858.SZ", "300750.SZ", "000001.SZ", "002594.SZ"]}',
 '{"rows_count": 1065, "data_quality": 0.95, "symbols": 5}',
 45.2, 1024000000),

('2024-11-01T10:00:00Z-stockai-001', 'ai_recommend', 'http', '2024-11-01 10:02:45', '2024-11-01 10:03:12', 27.3, 'SUCCESS',
 '{"run_id": "2024-11-01T10:00:00Z-stockai-001", "strategy": "ai_topk", "k": 5}',
 '{"recommendations": 5, "avg_score": 7.62, "avg_confidence": 0.88}',
 78.6, 768000000),

('2024-11-01T10:00:00Z-stockai-001', 'backtest', 'http', '2024-11-01 10:03:12', '2024-11-01 10:05:48', 156.7, 'SUCCESS',
 '{"run_id": "2024-11-01T10:00:00Z-stockai-001", "weights": {"600519.SH": 0.25, "000858.SZ": 0.20, "300750.SZ": 0.18, "000001.SZ": 0.15, "002594.SZ": 0.12}}',
 '{"total_return": 0.2568, "sharpe_ratio": 1.35, "max_drawdown": -0.0845}',
 65.8, 1280000000),

('2024-11-01T10:00:00Z-stockai-001', 'generate_report', 'http', '2024-11-01 10:05:48', '2024-11-01 10:06:35', 47.2, 'SUCCESS',
 '{"run_id": "2024-11-01T10:00:00Z-stockai-001"}',
 '{"report_url": "/reports/2024-11-01T10:00:00Z-stockai-001.pdf", "pages": 12}',
 35.4, 512000000),

-- 第二个流程的追踪数据
('2024-11-02T10:00:00Z-stockai-002', 'prepare_params', 'python', '2024-11-02 10:00:00', '2024-11-02 10:00:02', 2.8, 'SUCCESS',
 '{"symbols": ["002594.SZ", "300750.SZ", "600519.SH"], "strategy": "momentum"}',
 '{"run_id": "2024-11-02T10:00:00Z-stockai-002", "k": 3, "start_date": "2024-01-01", "end_date": "2024-11-01"}',
 22.1, 480000000),

('2024-11-02T10:00:00Z-stockai-002', 'fetch_data', 'http', '2024-11-02 10:00:02', '2024-11-02 10:02:15', 133.6, 'SUCCESS',
 '{"run_id": "2024-11-02T10:00:00Z-stockai-002", "symbols": ["002594.SZ", "300750.SZ", "600519.SH"]}',
 '{"rows_count": 639, "data_quality": 0.93, "symbols": 3}',
 38.7, 896000000),

('2024-11-02T10:00:00Z-stockai-002', 'ai_recommend', 'http', '2024-11-02 10:02:15', '2024-11-02 10:02:42', 27.1, 'SUCCESS',
 '{"run_id": "2024-11-02T10:00:00Z-stockai-002", "strategy": "momentum", "k": 3}',
 '{"recommendations": 3, "avg_score": 7.9, "avg_confidence": 0.87}',
 82.3, 720000000),

('2024-11-02T10:00:00Z-stockai-002', 'backtest', 'http', '2024-11-02 10:02:42', '2024-11-02 10:05:40', 178.3, 'SUCCESS',
 '{"run_id": "2024-11-02T10:00:00Z-stockai-002", "weights": {"002594.SZ": 0.30, "300750.SZ": 0.25, "600519.SH": 0.20}}',
 '{"total_return": 0.1832, "sharpe_ratio": 1.12, "max_drawdown": -0.1256}',
 71.2, 1152000000)

ON CONFLICT DO NOTHING;

-- ========================================
-- 11. 生成示例运行审计数据
-- ========================================

INSERT INTO audit.t_run_audit (
    run_id, flow_name, project_name, trigger_type, trigger_by,
    params, status, start_time, end_time, total_duration,
    node_count, success_count, failed_count,
    model_name, model_version, report_uri, final_metrics,
    overall_quality_score, success_rate, api_calls_used, compute_time_seconds
) VALUES
('2024-11-01T10:00:00Z-stockai-001', 'stock_ai_flow', 'stock_ai', 'manual', 'admin',
 '{"symbols": ["600519.SH", "000858.SZ", "300750.SZ", "000001.SZ", "002594.SZ"], "strategy": "ai_topk", "k": 5, "start_date": "2024-01-01", "end_date": "2024-11-01"}',
 'SUCCESS', '2024-11-01 10:00:00', '2024-11-01 10:06:35', 395.2,
 5, 5, 0,
 'qwen2.5-coder', 'v2.1.0', '/reports/2024-11-01T10:00:00Z-stockai-001.pdf',
 '{"total_return": 0.2568, "sharpe_ratio": 1.35, "max_drawdown": -0.0845, "win_rate": 0.65}',
 88.5, 100.0, 156, 395.2,

('2024-11-02T10:00:00Z-stockai-002', 'stock_ai_flow', 'stock_ai', 'manual', 'admin',
 '{"symbols": ["002594.SZ", "300750.SZ", "600519.SH"], "strategy": "momentum", "k": 3, "start_date": "2024-01-01", "end_date": "2024-11-01"}',
 'SUCCESS', '2024-11-02 10:00:00', '2024-11-02 10:05:40', 340.8,
 4, 4, 0,
 'deepseek-r1', 'v1.8.0', '/reports/2024-11-02T10:00:00Z-stockai-002.pdf',
 '{"total_return": 0.1832, "sharpe_ratio": 1.12, "max_drawdown": -0.1256, "win_rate": 0.58}',
 86.2, 100.0, 124, 340.8

ON CONFLICT (run_id) DO NOTHING;

-- ========================================
-- 12. 清理临时函数
-- ========================================

DROP FUNCTION IF EXISTS stock_data.generate_sample_price_data(VARCHAR, DATE, DATE, DECIMAL, DECIMAL);

COMMIT;

-- 输出数据初始化完成信息
DO $$
BEGIN
    RAISE NOTICE '========================================';
    RAISE NOTICE '示例数据初始化完成';
    RAISE NOTICE '已插入数据:';
    RAISE NOTICE '  股票信息: 15支股票';
    RAISE NOTICE '  交易日历: 2024年11-12月交易日';
    RAISE NOTICE '  日线数据: 5支股票的模拟价格数据';
    RAISE NOTICE '  财务数据: 5份三季报数据';
    RAISE NOTICE '  财务指标: 10个交易日的指标数据';
    RAISE NOTICE '  公司公告: 8条示例公告';
    RAISE NOTICE '  板块信息: 16个板块分类';
    RAISE NOTICE '  AI推荐: 8条推荐记录';
    RAISE NOTICE '  回测结果: 2个策略回测结果';
    RAISE NOTICE '  流程追踪: 9个节点执行记录';
    RAISE NOTICE '  运行审计: 2次完整流程审计';
    RAISE NOTICE '========================================';
END $$;